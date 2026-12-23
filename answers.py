"""Permission requests you can answer from Claudito.

claudito-answer, a hook that waits, leaves each request in
$XDG_RUNTIME_DIR/claudito/ask/<id>.json; claudito-watch shows the newest one of
the session on screen, and takes away those already settled in the terminal;
the buttons leave the answer in <id>.answer. The folder is only yours.

Only requests that can be read whole are offered: you never approve something
that Claudito would have to cut or that hides characters.
"""
import json
import os
import re
import tempfile

RUNTIME = os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}"
DIR = os.path.join(RUNTIME, "claudito")
ASK_DIR = os.path.join(DIR, "ask")
VIEW = os.path.join(DIR, "view.json")
SETTINGS = os.path.join(os.path.expanduser("~"), ".local", "state", "claudito", "omarchy.json")

ID = re.compile(r"[0-9a-f]{32}")
MAX_CHARS = 500
MAX_LINES = 12
GRACE_SECONDS = 2.0   # the session's state may land just after its request

# What to show of each tool: the whole of what it would do. Editing files is
# not here: a file's name doesn't say what would change in it.
SHOWN = {"Bash": "command", "WebFetch": "url", "WebSearch": "query", "Read": "file_path"}


def read_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def enabled():
    s = read_json(SETTINGS)
    return isinstance(s, dict) and s.get("answer") is True


def question(tool, args):
    """The text to approve, or None if it has to be answered in the terminal."""
    if tool not in SHOWN or not isinstance(args, dict) or args.get("dangerouslyDisableSandbox"):
        return None
    text = args.get(SHOWN[tool])
    if not isinstance(text, str) or not text.strip():
        return None
    text = text.strip("\n")
    if len(text) > MAX_CHARS or text.count("\n") >= MAX_LINES:
        return None
    if not all(c.isprintable() or c in "\n\t" for c in text):   # also bidi and zero-width marks
        return None
    return text


def write(path, text):
    fd, tmp = tempfile.mkstemp(dir=ASK_DIR, prefix=".tmp-")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(text)
        os.replace(tmp, path)
    except BaseException:
        os.unlink(tmp)
        raise


def path_of(ask_id, ext):
    return os.path.join(ASK_DIR, ask_id + ext)


def drop(ask_id):
    for ext in (".json", ".answer"):
        try:
            os.unlink(path_of(ask_id, ext))
        except OSError:
            pass


def reply(ask_id, answer):
    """Leaves your answer. False if that request is no longer there."""
    if not ID.fullmatch(ask_id) or answer not in ("allow", "deny") or not os.path.isfile(path_of(ask_id, ".json")):
        return False
    write(path_of(ask_id, ".answer"), answer)
    return True


def pending():
    """The requests waiting for an answer, newest first."""
    out = []
    try:
        names = os.listdir(ASK_DIR)
    except OSError:
        return out
    for name in names:
        stem, ext = os.path.splitext(name)
        if ext != ".json" or not ID.fullmatch(stem) or os.path.exists(path_of(stem, ".answer")):
            continue
        r = read_json(os.path.join(ASK_DIR, name))
        if isinstance(r, dict) and all(isinstance(r.get(k), str) for k in ("session", "tool", "text")) \
                and isinstance(r.get("ts"), (int, float)):
            out.append({**r, "id": stem})
    return sorted(out, key=lambda r: r["ts"], reverse=True)


def current(view, views, now):
    """{"id", "tool", "text"} to ask about for the session shown, or {}. Drops
    the requests of sessions that no longer wait: you answered in the terminal."""
    found = {}
    for r in pending():
        if (views.get(r["session"]) or {}).get("mode") != "waiting":
            if now - r["ts"] > GRACE_SECONDS:
                drop(r["id"])
        elif not found and r["session"] == view.get("session"):
            found = {k: r[k] for k in ("id", "tool", "text")}
    return found
