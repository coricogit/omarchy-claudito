"""What Claudito works out from what it has seen: when the 5-hour limit will
run out at the current pace, and what Claude Code did today.

Pure functions over plain lists and dicts, so they can be tested without
files; claudito-usage and claudito-watch keep the data on disk.
"""
import datetime as dt

# ---------- Limit forecast ----------

HISTORY_SECONDS = 6 * 3600    # samples older than this are dropped
PACE_SECONDS = 30 * 60        # the pace is measured over the last half hour
MIN_SPAN_SECONDS = 5 * 60     # and needs at least this much of it
SAME_WINDOW_SECONDS = 120     # resetsAt jitters a little between reports


def record(samples, now, pct, resets):
    """samples with [now, pct, resets] added, old ones and repeats dropped."""
    if not isinstance(pct, (int, float)):
        return samples
    kept = [s for s in samples if isinstance(s, list) and len(s) == 3
            and isinstance(s[0], (int, float)) and now - s[0] <= HISTORY_SECONDS]
    if kept and kept[-1][1] == pct and now - kept[-1][0] < 60:
        return kept
    kept.append([now, pct, resets])
    return kept


def forecast(samples, now, pct, resets):
    """When pct reaches 100 at the pace of the last half hour, as
    {"at", "beforeReset", "perHour"}; None if it isn't climbing, or there is
    too little to go on."""
    if not isinstance(pct, (int, float)) or pct >= 100:
        return None

    def same_window(r):
        if resets is None or r is None:
            return resets is None and r is None
        return abs(r - resets) <= SAME_WINDOW_SECONDS

    window = [s for s in samples if now - s[0] <= PACE_SECONDS and same_window(s[2])]
    if not window:
        return None
    t0, p0 = window[0][0], window[0][1]
    span = now - t0
    if span < MIN_SPAN_SECONDS or pct <= p0:
        return None
    per_second = (pct - p0) / span
    at = now + (100 - pct) / per_second
    return {
        "at": at,
        "beforeReset": resets is not None and at < resets,
        "perHour": round(per_second * 3600, 1),
    }


# ---------- Today's timeline ----------

# Modes worth a stretch on the timeline; "thinking" counts with the hat it
# keeps, and resting modes end a stretch.
WORK_MODES = {"build", "terminal", "search", "explore", "lead", "plan", "create", "work", "thinking"}
MERGE_SECONDS = 20       # a gap this short joins two stretches of the same mode
MAX_SPANS = 2000


def day_of(ts):
    return dt.datetime.fromtimestamp(ts).strftime("%Y-%m-%d")


def track(log, now, mode, project):
    """The day log after seeing mode at now: {"date", "spans": [[start, end,
    mode, project], ...], "open": bool}. A new day starts a new log."""
    today = day_of(now)
    if not isinstance(log, dict) or log.get("date") != today:
        log = {"date": today, "spans": [], "open": False}
    spans = log["spans"]
    if mode not in WORK_MODES:
        log["open"] = False
        return log
    if mode == "thinking" and spans and log["open"]:
        spans[-1][1] = now   # thinking between tools keeps the last hat
        return log
    project = str(project or "")[:60]
    last = spans[-1] if spans else None
    if last and last[2] == mode and last[3] == project and (log["open"] or now - last[1] <= MERGE_SECONDS):
        last[1] = now
    else:
        if last and log["open"]:
            last[1] = now
        spans.append([now, now, mode, project])
        del spans[:-MAX_SPANS]
    log["open"] = True
    return log


def summary(log, now):
    """Today's stretches and seconds per mode, for the usage card."""
    if not isinstance(log, dict) or log.get("date") != day_of(now):
        return {"spans": [], "totals": {}, "seconds": 0}
    spans, totals = [], {}
    for s in log.get("spans", []):
        if not (isinstance(s, list) and len(s) == 4):
            continue
        start, end, mode, project = s
        if not all(isinstance(v, (int, float)) for v in (start, end)) or mode not in WORK_MODES:
            continue
        end = max(end, start + 1)
        spans.append({"start": start, "end": end, "mode": mode, "project": str(project)[:60]})
        totals[mode] = totals.get(mode, 0) + (end - start)
    return {"spans": spans, "totals": totals, "seconds": sum(totals.values())}
