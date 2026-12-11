"""The plan limit closest to running out, from what Claude Code's status line
last reported (claudito-statusline), for the battery over Claudito's head."""
import json

KEYS = ("five_hour", "seven_day")


def rows(statusline, now):
    """[(percent, when it resets or None)]. Windows that have reset since the
    report count as 0."""
    limits = (statusline or {}).get("rate_limits") if isinstance(statusline, dict) else None
    out = []
    for key in KEYS:
        lim = (limits or {}).get(key) if isinstance(limits, dict) else None
        if not isinstance(lim, dict):
            continue
        pct, at = lim.get("used_percentage"), lim.get("resets_at")
        if not isinstance(pct, (int, float)) or isinstance(pct, bool):
            continue
        if not isinstance(at, (int, float)) or isinstance(at, bool):
            at = None
        elif at <= now:
            pct, at = 0, None
        out.append((max(0.0, min(100.0, float(pct))), at))
    return out


def closest(limit_rows):
    """{"pct", "resetsAt"} of the limit closest to running out, or {}."""
    if not limit_rows:
        return {}
    pct, at = max(limit_rows, key=lambda r: (r[0], r[1] or 0))
    return {"pct": pct, "resetsAt": at or 0}


def load(path):
    """What the status line last reported, or None."""
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def five_hour(statusline, now):
    """(percent, when it resets) of the 5-hour window, or None. A window that
    has reset since the report counts as 0."""
    limits = statusline.get("rate_limits") if isinstance(statusline, dict) else None
    lim = limits.get("five_hour") if isinstance(limits, dict) else None
    if not isinstance(lim, dict):
        return None
    return next(iter(rows({"rate_limits": {"five_hour": lim}}, now)), None)


def read(path, now):
    return closest(rows(load(path), now))


def seven_day(statusline, now):
    """(percent, when it resets) of the weekly limit, or None. A window that
    has reset since the report counts as 0."""
    limits = statusline.get("rate_limits") if isinstance(statusline, dict) else None
    lim = limits.get("seven_day") if isinstance(limits, dict) else None
    if not isinstance(lim, dict):
        return None
    return next(iter(rows({"rate_limits": {"seven_day": lim}}, now)), None)
