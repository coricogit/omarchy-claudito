"""The processes above a Claude Code session, so the shell can bring its
terminal (or app) to the front: Buddy.qml looks for the first of these pids
that owns a Hyprland window."""
MAX_DEPTH = 16


def parent_of(pid):
    try:
        with open(f"/proc/{pid}/stat", "rb") as f:
            stat = f.read()
    except OSError:
        return 0
    fields = stat.rpartition(b")")[2].split()   # after the name: state, ppid, ...
    try:
        return int(fields[1])
    except (IndexError, ValueError):
        return 0


def ancestors(pid, parent=parent_of, depth=MAX_DEPTH):
    """[pid, its parent, its grandparent, ...] up to (not including) init."""
    out = []
    while isinstance(pid, int) and pid > 1 and pid not in out and len(out) < depth:
        out.append(pid)
        pid = parent(pid)
    return out
