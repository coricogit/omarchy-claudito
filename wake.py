"""Sleeps until a file changes in some folders, something pokes it, or a timeout.

Linux inotify through ctypes, with nothing to install. Where inotify can't be
had, wait() falls back to sleeping at most `fallback` seconds, so a caller that
polls still sees every change, only later. A folder that doesn't exist yet is
looked for again on every wait(), which then lasts at most `missing` seconds.
"""
import ctypes
import ctypes.util
import os
import select
import struct
import time

IN_CLOSE_WRITE = 0x008
IN_MOVED_FROM = 0x040
IN_MOVED_TO = 0x080
IN_CREATE = 0x100
IN_DELETE = 0x200
IN_DELETE_SELF = 0x400
IN_MOVE_SELF = 0x800
IN_IGNORED = 0x8000
IN_NONBLOCK = 0o4000
IN_CLOEXEC = 0o2000000
MASK = IN_CLOSE_WRITE | IN_MOVED_FROM | IN_MOVED_TO | IN_CREATE | IN_DELETE | IN_DELETE_SELF | IN_MOVE_SELF
EVENT = struct.Struct("iIII")


class Watch:
    def __init__(self, folders, want=None, fallback=0.5, missing=5.0):
        """want(folder, name) says whether a change to that file is worth waking for."""
        self.folders = list(folders)
        self.want = want or (lambda folder, name: True)
        self.fallback, self.missing = fallback, missing
        self.wds = {}
        self.fd = None
        self.poke_r, self.poke_w = os.pipe2(os.O_NONBLOCK | os.O_CLOEXEC)
        try:
            self.libc = ctypes.CDLL(ctypes.util.find_library("c") or "libc.so.6", use_errno=True)
            fd = self.libc.inotify_init1(IN_NONBLOCK | IN_CLOEXEC)
            self.fd = fd if fd >= 0 else None
        except (OSError, AttributeError):
            self.fd = None
        self.watch_folders()

    @property
    def live(self):
        return self.fd is not None

    def watch_folders(self):
        """Watches the folders not watched yet; True if all of them are."""
        if self.fd is None:
            return False
        watched = set(self.wds.values())
        for folder in self.folders:
            if folder not in watched:
                wd = self.libc.inotify_add_watch(self.fd, os.fsencode(folder), MASK)
                if wd >= 0:
                    self.wds[wd] = folder
        return len(self.wds) == len(self.folders)

    def poke(self):
        """Wakes wait() from another thread."""
        try:
            os.write(self.poke_w, b"x")
        except BlockingIOError:
            pass   # already poked

    def wait(self, timeout):
        """Returns when a wanted file changed, wait() was poked, or after timeout seconds."""
        timeout = max(0.0, timeout)
        if self.fd is None:
            timeout = min(timeout, self.fallback)
        elif not self.watch_folders():
            timeout = min(timeout, self.missing)
        fds = [self.poke_r] + ([self.fd] if self.fd is not None else [])
        end = time.monotonic() + timeout
        while True:
            left = end - time.monotonic()
            if left <= 0:
                return
            ready, _, _ = select.select(fds, [], [], left)
            if not ready:
                return
            if self.poke_r in ready:
                self.drain_pokes()
                return
            if self.read_events():
                return

    def drain_pokes(self):
        try:
            while os.read(self.poke_r, 64):
                pass
        except BlockingIOError:
            pass

    def read_events(self):
        """True if any event was for a wanted file (or a watch went away)."""
        hit = False
        while True:
            try:
                data = os.read(self.fd, 64 * 1024)
            except BlockingIOError:
                return hit
            except OSError:
                return True
            i = 0
            while i + EVENT.size <= len(data):
                wd, mask, _, length = EVENT.unpack_from(data, i)
                name = data[i + EVENT.size:i + EVENT.size + length].rstrip(b"\0").decode("utf-8", "replace")
                i += EVENT.size + length
                if mask & IN_IGNORED:   # the folder went away: watch it again once it's back
                    self.wds.pop(wd, None)
                    hit = True
                elif mask & IN_MOVE_SELF:   # renamed away: look for the path again
                    if self.wds.pop(wd, None) is not None:
                        self.libc.inotify_rm_watch(self.fd, wd)
                    hit = True
                elif mask & IN_DELETE_SELF:
                    hit = True
                elif wd in self.wds and self.want(self.wds[wd], name):
                    hit = True
