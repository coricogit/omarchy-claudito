import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons

import "code/hats.js" as Hats

// What Claude Code is doing right now. claudito-watch, run by Buddy.qml, picks
// the session to show and its mode and writes them to
// $XDG_RUNTIME_DIR/claudito/view.json, with the other awake sessions, its
// subagents, the summary of its last turn and the plan limit closest to
// running out; this reads that file and works out the hat and caption.
// Shared by the desktop buddy and the bar widget.
Item {
  id: root
  visible: false

  property string mode: "sleep"
  property string hat: "nightcap"
  property string tool: ""
  property string detail: ""
  property string project: ""
  property string session: ""
  // What it goes back to doing once you answer, while it waits.
  property string resume: ""
  property real ts: 0
  // When you sent the message being worked on.
  property real turn: 0
  // [{id, mode, detail, type}] of its subagents at work.
  property var agents: []
  // What the last turn did: {add, del, files, cmds, errs}, or {}.
  property var stats: ({})
  // {done, total} of its to-do list, or {}.
  property var tasks: ({})
  // The permission request that can be answered from here {id, tool, text}, or {}.
  // A new one can't be clicked at once: the click may have been for the last one.
  property var ask: ({})
  property string answeredId: ""
  readonly property bool asking: mode === "waiting" && !!ask.id
  readonly property bool askReady: asking && !askSettle.running
  Timer { id: askSettle; interval: 700 }
  // The process of the session and its parents, to find its window.
  property var pids: []
  // The other awake sessions [{session, mode, tool, detail, project, resume, pids}]
  // and how many more there are.
  property var others: []
  property int moreOthers: 0
  // {pct, resetsAt} of the plan limit closest to running out, or {}.
  property var limit: ({})
  // The season where you live, and any special date (Christmas, Halloween…), "" until known.
  property string season: ""
  property string holiday: ""
  property real now: Date.now() / 1000

  readonly property bool busy: toolModes.indexOf(mode) >= 0 || mode === "thinking" || mode === "compact"
  readonly property var toolModes: ["build", "terminal", "search", "explore", "lead", "plan", "create", "work"]

  readonly property real limitPct: typeof limit.pct === "number" ? limit.pct : -1
  readonly property bool limitReached: limitPct >= 100 && (limit.resetsAt || 0) > now
  // At the limit Claude Code can't work: Claudito naps until the reset.
  readonly property string shownMode: limitReached && ["idle", "sleep", "done"].indexOf(mode) >= 0 ? "sleep" : mode
  // "Task 4 of 7": the one it is on, while it works or waits.
  readonly property int taskTotal: tasks.total > 1 && (busy || mode === "waiting" || mode === "oops") ? tasks.total : 0
  readonly property int taskNow: Math.min(taskTotal, (tasks.done || 0) + 1)
  readonly property bool summary: mode === "done" && Object.keys(stats).length > 0

  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || ("/run/user/" + Quickshell.env("UID"))
  readonly property string viewPath: runtimeDir + "/claudito/view.json"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // Hook text is untrusted: keep it short and on one line.
  function clean(value, limit) {
    var text = String(value || "").replace(/\s+/g, " ").trim()
    return text.length > limit ? text.slice(0, limit - 1) + "…" : text
  }

  // Your answer to the request shown.
  function reply(allow) {
    if (!askReady) return
    answeredId = ask.id
    Quickshell.execDetached(["/usr/bin/python3", "-B", String(Qt.resolvedUrl("claudito-answer")).replace(/^file:\/\//, ""),
                             "reply", ask.id, allow ? "allow" : "deny"])
    ask = {}
  }

  // As it comes, or nothing: what you approve is never cut (answers.py checks it too).
  function cleanAsk(a) {
    if (!a || typeof a !== "object" || typeof a.text !== "string" || a.text === "" || a.text.length > 500
        || !/^[0-9a-f]{32}$/.test(String(a.id)) || a.id === answeredId) return {}
    return { id: a.id, tool: clean(a.tool, 40), text: a.text }
  }

  function num(value) {
    var n = Number(value)
    return isFinite(n) && n > 0 ? n : 0
  }

  function cleanPids(list) {
    if (!Array.isArray(list)) return []
    return list.slice(0, 16).map(function(p) { return Math.floor(Number(p)) }).filter(function(p) { return p > 1 })
  }

  function labelFor(m, t, d) {
    switch (m) {
    case "wake": return strings.t("mode.wake")
    case "thinking": return strings.t("mode.thinking")
    case "build": return d ? strings.t("mode.build").arg(d) : strings.t("mode.buildPlain")
    case "terminal": return d ? strings.t("mode.terminal").arg(d) : strings.t("mode.terminalPlain")
    case "search": return d ? strings.t("mode.search").arg(d) : strings.t("mode.searchPlain")
    case "explore": return d ? strings.t("mode.explore").arg(d) : strings.t("mode.explorePlain")
    case "lead": return d ? strings.t("mode.lead").arg(d) : strings.t("mode.leadPlain")
    case "plan": return strings.t("mode.plan")
    case "create": return d ? strings.t("mode.create").arg(d) : strings.t("mode.createPlain")
    case "work": return t ? strings.t("mode.work").arg(t) : strings.t("mode.workPlain")
    case "compact": return strings.t("mode.compact")
    case "waiting": return waitingLabel(t, d)
    case "oops": return strings.t("mode.oops")
    case "done": return strings.t("mode.done")
    case "idle": return strings.t("mode.idle")
    default: return strings.t("mode.sleep")
    }
  }

  // While it waits for a permission: what it wants to do ("Wants to run"),
  // from the mode of what it goes back to; the plain "Needs you!" otherwise.
  function waitingLabel(t, d) {
    if (!d || !t) return strings.t("mode.waiting")
    var kinds = ["build", "terminal", "search", "explore", "lead", "create"]
    return kinds.indexOf(resume) >= 0 ? strings.t("ask." + resume) : strings.t("ask.tool").arg(t)
  }
  // The command, file or search it asks for, shown under the label while it waits.
  readonly property string waitingDetail: mode === "waiting" && tool !== "" ? (asking ? ask.text : detail) : ""

  // The hat a session wears: while it waits, the one of what it goes back to.
  function hatOf(m, resumeMode) {
    if (m === "waiting") return Hats.hatFor(resumeMode || "thinking")
    if (m === "oops") return ""
    return Hats.hatFor(m)
  }

  function shortTime(sec) {
    sec = Math.max(0, Math.round(sec))
    var h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60)
    if (h > 0) return strings.t("dur.hm").arg(h).arg(m)
    if (m > 0) return strings.t("dur.m").arg(m)
    return strings.t("dur.s").arg(sec)
  }

  readonly property string label: {
    if (limitReached && shownMode === "sleep") return strings.t("limit.reached")
    if (summary && turn > 0 && ts > turn) return strings.t("summary.doneIn").arg(shortTime(ts - turn))
    return labelFor(mode, tool, detail)
  }

  // The lines under the label: the summary of the task, or the project.
  readonly property var subLines: {
    if (limitReached && shownMode === "sleep")
      return [strings.t("limit.backAt").arg(new Date(limit.resetsAt * 1000).toLocaleTimeString(Qt.locale(Commons.I18n.formatLocale), "HH:mm"))]
    if (summary) {
      var out = []
      var add = Commons.I18n.formatNumber(stats.add || 0), del = Commons.I18n.formatNumber(stats.del || 0)
      if (stats.files > 0 || stats.add > 0 || stats.del > 0)
        out.push(strings.tn("summary.lines", stats.files || 0).arg(add).arg(del).arg(Commons.I18n.formatNumber(stats.files || 0)))
      if (stats.cmds > 0 || stats.errs > 0)
        out.push(strings.tn("summary.cmds", stats.cmds || 0).arg(Commons.I18n.formatNumber(stats.cmds || 0))
                 + " · " + strings.tn("summary.errs", stats.errs || 0).arg(Commons.I18n.formatNumber(stats.errs || 0)))
      return out
    }
    if (!project || mode === "sleep") return []
    var line = agents.length > 1 ? project + " · " + strings.tn("agents", agents.length).arg(agents.length) : project
    return taskTotal > 0
      ? [line, strings.t("tasks").arg(Commons.I18n.formatNumber(taskNow)).arg(Commons.I18n.formatNumber(taskTotal))] : [line]
  }

  function readView(text) {
    var v
    try {
      v = JSON.parse(text)
    } catch (e) {
      return   // try again on the next read
    }
    if (!v || typeof v !== "object") return
    var before = session
    tool = clean(v.tool, 40)
    detail = clean(v.detail, 60)
    project = clean(v.project, 60)
    season = clean(v.season, 10)
    holiday = clean(v.holiday, 16)
    resume = clean(v.resume, 20)
    ts = num(v.ts)
    turn = num(v.turn)
    pids = cleanPids(v.pids)
    var list = Array.isArray(v.agents) ? v.agents.slice(0, 12) : []
    agents = list.filter(function(a) { return a && typeof a === "object" }).map(function(a) {
      return { id: clean(a.id, 64), mode: clean(a.mode, 20) || "thinking", detail: clean(a.detail, 60), type: clean(a.type, 32) }
    })
    var st = v.stats && typeof v.stats === "object" ? v.stats : {}
    var nextStats = {}
    var keys = ["add", "del", "files", "cmds", "errs"]
    for (var i = 0; i < keys.length; i++) if (num(st[keys[i]]) > 0) nextStats[keys[i]] = Math.floor(num(st[keys[i]]))
    stats = nextStats
    var t = v.tasks && typeof v.tasks === "object" ? v.tasks : {}
    tasks = num(t.total) > 0 ? { done: Math.floor(num(t.done)), total: Math.min(60, Math.floor(num(t.total))) } : {}
    var nextAsk = cleanAsk(v.ask)
    if (nextAsk.id && nextAsk.id !== ask.id) askSettle.restart()
    if (nextAsk.id !== ask.id) ask = nextAsk
    var crowd = Array.isArray(v.others) ? v.others.slice(0, 3) : []
    others = crowd.filter(function(o) { return o && typeof o === "object" }).map(function(o) {
      return { session: clean(o.session, 64), mode: clean(o.mode, 20) || "idle", tool: clean(o.tool, 40),
               detail: clean(o.detail, 60), project: clean(o.project, 40), resume: clean(o.resume, 20),
               pids: cleanPids(o.pids) }
    })
    moreOthers = Math.min(99, Math.floor(num(v.more)))
    var lim = v.limit && typeof v.limit === "object" ? v.limit : {}
    limit = typeof lim.pct === "number" && isFinite(lim.pct)
      ? { pct: Math.max(0, Math.min(100, lim.pct)), resetsAt: num(lim.resetsAt) } : {}
    show(clean(v.mode, 20) || "sleep", clean(v.session, 64), before)
  }

  function show(next, nextSession, before) {
    var was = mode
    session = nextSession || ""
    if (next === mode && session === before) return
    mode = next
    if (mode === "waiting") {
      // Keep the hat of what it was doing; coming from rest, the one of what it will do.
      if (["idle", "sleep", "done", "wake", ""].indexOf(was) >= 0 || session !== before) hat = hatOf("waiting", resume)
    } else if (mode !== "oops") hat = Hats.hatFor(mode)
  }

  // claudito-watch replaces the file atomically and creates it (and its
  // folder) only once it starts, so it is looked for every 2s until then.
  LiveFile {
    id: viewFile
    path: root.viewPath
    retryInterval: 2000
    onUpdated: viewFile.exists ? root.readView(viewFile.text) : root.show("sleep", "", root.session)
  }

  // The clock for the limit's reset. `now` only decides limitReached, so it
  // runs only while a limit is reached, waking at the reset (at most a minute
  // apart, so a suspend can't leave it late), and is set fresh whenever a new
  // limit arrives.
  onLimitChanged: root.now = Date.now() / 1000
  Timer {
    interval: Math.max(1000, Math.min(60000, ((root.limit.resetsAt || 0) - root.now) * 1000 + 500))
    running: root.limitReached
    repeat: true
    onTriggered: root.now = Date.now() / 1000
  }
}
