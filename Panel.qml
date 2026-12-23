import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons

import "code/mini.js" as Mini
import "code/skins.js" as Skins
import "ui"

// Claude usage in the Omarchy bar: a tiny Claudito plus how much of the
// 5-hour window you've used. The panel shows the plan limits, the current
// Claude Code session, token history, the account, and the desktop buddy's
// settings. Data comes from claudito-usage, next to this file; claudito-hook
// and claudito-statusline feed it once ./setup has connected Claude Code.
Panel {
  id: root
  moduleName: "corico.claudito"
  ipcTarget: "corico.claudito.panel"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  ClauditoState { id: claude }
  readonly property alias claudeState: claude   // for AskSection
  BuddySettings { id: buddySettings }
  // For the section and component files, which can't see this file's ids.
  readonly property var translations: strings
  readonly property var clauditoState: claude
  readonly property var buddyStore: buddySettings

  readonly property string backend: String(Qt.resolvedUrl("claudito-usage")).replace(/^file:\/\//, "")
  readonly property string setupScript: String(Qt.resolvedUrl("setup")).replace(/^file:\/\//, "")
  readonly property var hostWindow: root.QsWindow.window
  readonly property bool primaryBar: !Quickshell.screens.length || (hostWindow && hostWindow.screen === Quickshell.screens[0])
  readonly property color fg: root.bar ? root.bar.foreground : Commons.Color.foreground
  readonly property color dim: Qt.darker(fg, 1.4)
  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family
  // Claudito's body colour, used for the panel's accents too.
  readonly property var skinColors: Skins.colors(buddySettings.skin, Skins.hexOf(Commons.Color.accent))
  readonly property color coral: skinColors.front
  readonly property var act: usage && usage.activity && typeof usage.activity === "object" ? usage.activity : null

  property var usage: null
  property bool connected: true
  property string connectError: ""
  property string backendError: ""
  property real now: Date.now() / 1000
  property bool showEmail: false
  property int period: 0   // 0 today, 1 week, 2 month
  property string activeTab: "now"  // "now" | "activity" | "buddy"
  function plainTip(s) { return String(s || "").replace(/[<>]/g, "") }

  readonly property var account: usage && usage.account ? usage.account : ({})
  readonly property var live: usage ? usage.live : null
  readonly property var limits: live && live.limits ? live.limits : ({})
  readonly property var five: limits.five_hour || null
  readonly property var week: limits.seven_day || null
  readonly property real fivePct: limitPct(five)
  readonly property real weekPct: limitPct(week)
  readonly property real barPrimaryPct: fivePct >= 0 ? fivePct : weekPct
  // When the 5-hour window runs out at the pace of the last half hour, from
  // claudito-usage; null when it isn't climbing or the window has reset.
  readonly property var fiveForecast: five && five.forecast && typeof five.forecast.at === "number"
    && limitPct(five) > 0 && five.forecast.at > now ? five.forecast : null
  readonly property bool runningOut: !!fiveForecast && fiveForecast.beforeReset === true
  // The week against an even pace to its reset (as insights.week_pace works
  // it out): {expected, ahead, perDay}, or null without a reset to go by.
  readonly property var weekPace: {
    if (!week || typeof week.resetsAt !== "number" || week.resetsAt <= now || weekPct < 0) return null
    var span = 7 * 86400, left = Math.min(span, week.resetsAt - now)
    var expected = 100 * (1 - left / span)
    return { expected: expected, ahead: weekPct - expected,
             perDay: Math.max(0, 100 - weekPct) / Math.max(left / 86400, 1 / 24) }
  }
  readonly property bool weekAhead: !!weekPace && weekPct >= 25 && weekPace.ahead >= 10
  readonly property bool strained: fivePct >= 80 || weekPct >= 80 || runningOut || weekAhead
  readonly property string season: buddySettings.seasonFor(claude.season, claude.holiday)
  readonly property string seasonHat: buddySettings.wearHat ? season : ""
  readonly property string seasonOutfit: buddySettings.wearOutfit ? season : ""
  readonly property string miniWorkHat: (claude.busy || claude.mode === "waiting" || claude.mode === "done") ? claude.hat : ""
  readonly property bool canFocusSession: claude.pids.length > 0 && claude.mode !== "sleep"
  readonly property real limitsAt: live ? (live.limitsUpdated || live.updated || 0) : 0
  readonly property bool limitsFresh: !!limitsAt && now - limitsAt < (live && live.limitsFrom ? 900 : 120)
  readonly property var limitsProblem: usage && usage.limitsProblem && usage.limitsProblem.since ? usage.limitsProblem : null
  readonly property bool liveActive: !!(live && live.updated && now - live.updated < 120)
  readonly property var periodData: usage && usage.periods ? usage.periods[["today", "week", "month"][period]] : null

  readonly property string mood: {
    if (claude.mode === "waiting" || claude.mode === "oops") return "worried"
    if (claude.mode === "sleep") return "sleep"
    if (strained) return "worried"   // little left of the plan
    if (claude.busy) return "focus"
    return fivePct >= 50 ? "focus" : "happy"
  }

  // ---------- Formatting ----------
  // Percent of a plan limit, -1 if unknown. A window that has reset since
  // Claude Code last reported counts as empty.
  function limitPct(lim) {
    if (!lim || typeof lim.percent !== "number") return -1
    return typeof lim.resetsAt === "number" && lim.resetsAt <= now ? 0 : lim.percent
  }

  // The same with the time it resets, or the day too if it isn't within one.
  function limitText(lim) {
    var pct = pctText(limitPct(lim))
    if (!lim || typeof lim.resetsAt !== "number" || lim.resetsAt <= now) return pct
    var fmt = lim.resetsAt - now < 86400 ? "HH:mm" : "ddd HH:mm"
    return pct + " (" + new Date(lim.resetsAt * 1000).toLocaleString(Qt.locale(Commons.I18n.formatLocale), fmt) + ")"
  }

  function clockText(ts) {
    var fmt = ts - now < 86400 ? "HH:mm" : "ddd HH:mm"
    return new Date(ts * 1000).toLocaleString(Qt.locale(Commons.I18n.formatLocale), fmt)
  }

  function paceText(p) {
    if (!p) return ""
    var perDay = strings.t("pace.perDay").arg(Commons.I18n.formatNumber(Math.round(p.perDay)))
    var pts = Commons.I18n.formatNumber(Math.abs(Math.round(p.ahead)))
    if (Math.abs(p.ahead) < 2) return perDay + " · " + strings.t("pace.even")
    return perDay + " · " + strings.t(p.ahead > 0 ? "pace.over" : "pace.under").arg(pts)
  }

  // The same, short enough for a quota card; the full line is its tooltip.
  function paceShort(p) {
    if (!p) return ""
    if (Math.abs(p.ahead) < 2) return strings.t("pace.evenShort")
    return strings.t(p.ahead > 0 ? "pace.overShort" : "pace.underShort").arg(Commons.I18n.formatNumber(Math.abs(Math.round(p.ahead))))
  }

  function forecastShort(f) {
    if (!f) return ""
    return strings.t(f.beforeReset ? "forecast.beforeShort" : "forecast.afterShort").arg(clockText(f.at))
  }

  function forecastText(f) {
    if (!f) return ""
    return strings.t(f.beforeReset ? "forecast.before" : "forecast.after").arg(clockText(f.at))
  }

  // Theme-harmonized mode colors for today's timeline (stays legible on any dark/light Omarchy theme)
  readonly property var modeColors: ({
    build:    Qt.tint(Commons.Color.warning, Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.12)),
    terminal: Qt.rgba(fg.r, fg.g, fg.b, 0.52),
    search:   Commons.Color.accent,
    explore:  Qt.tint("#4eb886", Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.25)),
    lead:     Qt.lighter(Commons.Color.accent, 1.22),
    plan:     Qt.tint("#a07ce8", Qt.rgba(Commons.Color.accent.r, Commons.Color.accent.g, Commons.Color.accent.b, 0.18)),
    create:   Qt.tint("#e26b9a", Qt.rgba(Commons.Color.urgent.r, Commons.Color.urgent.g, Commons.Color.urgent.b, 0.2)),
    work:     Qt.rgba(fg.r, fg.g, fg.b, 0.70),
    thinking: Commons.Color.urgent
  })
  readonly property var today: usage && usage.today && Array.isArray(usage.today.spans) ? usage.today : null
  readonly property var todayModes: {
    if (!today || !today.totals) return []
    var t = today.totals
    return Object.keys(t).filter(function(k) { return modeColors[k] !== undefined })
      .sort(function(a, b) { return t[b] - t[a] })
      .map(function(k) { return { mode: k, seconds: t[k] } })
  }

  function seasonLabel(name) {
    if (name === "auto") {
      var active = (buddySettings.wearFestive && claude.holiday) ? claude.holiday : claude.season
      if (active)
        return strings.t("season.autoNow").arg(strings.t("season." + active).toLowerCase())
    }
    return strings.t("season." + name)
  }

  // " · 37/100" on an achievement not reached yet.
  function progress(a) {
    var value = Math.max(0, Number(a.value) || 0), goal = Math.max(0, Number(a.goal) || 0)
    if (a.id === "nightOwl") return ""
    if (a.id === "marathon") return " · " + fmtDuration(value)
    if (a.id === "million") return " · " + fmtTokens(value)
    return " · " + Commons.I18n.formatNumber(Math.floor(value)) + "/" + Commons.I18n.formatNumber(goal)
  }

  function pctText(v) { return v < 0 ? "?" : Commons.I18n.formatNumber(Math.round(v)) + "%" }

  function fmtTokens(n) {
    n = n || 0
    if (n >= 1e9) return Commons.I18n.formatNumber(n / 1e9, 1) + " B"
    if (n >= 1e6) return Commons.I18n.formatNumber(n / 1e6, 1) + " M"
    if (n >= 1e3) return Commons.I18n.formatNumber(n / 1e3, 1) + " k"
    return Commons.I18n.formatNumber(n)
  }

  function fmtDuration(sec) {
    sec = Math.max(0, Math.round(sec))
    var d = Math.floor(sec / 86400), h = Math.floor(sec % 86400 / 3600), m = Math.floor(sec % 3600 / 60)
    if (d > 0) return strings.t("dur.dh").arg(d).arg(h)
    if (h > 0) return strings.t("dur.hm").arg(h).arg(m)
    if (m > 0) return strings.t("dur.m").arg(m)
    return strings.t("dur.s").arg(sec)
  }

  function resetText(lim) {
    if (!lim || !lim.resetsAt) return lim && lim.percent === 0 ? strings.t("reset") : ""
    var left = lim.resetsAt - now
    if (left <= 0) return strings.t("reset")
    if (left < 86400) return strings.t("resetsIn").arg(fmtDuration(left))
    var d = new Date(lim.resetsAt * 1000)
    return strings.t("resetsAt").arg(d.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "ddd d, HH:mm"))
  }

  function maskEmail(e) {
    e = String(e || "")
    if (!e) return ""
    var at = e.indexOf("@")
    if (at < 0) return "•••"
    return e.slice(0, Math.min(2, at)) + "•••" + e.slice(at)
  }

  function levelColor(v) {
    return v >= 80 ? Commons.Color.urgent : v >= 60 ? Commons.Color.warning : fg
  }

  function barModeShort(m) {
    var known = ["build", "terminal", "search", "explore", "lead", "plan", "create", "work", "thinking"]
    return known.indexOf(m) >= 0 ? strings.t("day.mode." + m) : strings.t("bar.working")
  }

  readonly property string barLabelText: {
    var st = buddySettings.barStyle
    if (st === "icon") return ""
    var fiveStr = fivePct >= 0 ? pctText(fivePct) + (runningOut ? " → " + clockText(fiveForecast.at) : "") : ""
    if (st === "dual") {
      if (fivePct >= 0) return pctText(fivePct) + (weekPct >= 0 ? " · " + pctText(weekPct) : "") + (runningOut ? " → " + clockText(fiveForecast.at) : "")
      return weekPct >= 0 ? pctText(weekPct) : ""
    }
    if (st === "live") {
      if (claude.mode === "waiting")
        return "! " + strings.t("bar.waiting") + (fivePct >= 0 ? " · " + pctText(fivePct) : "")
      if (claude.busy) {
        var mult = claude.agents.length > 0 ? " ×" + Commons.I18n.formatNumber(claude.agents.length + 1) : ""
        return barModeShort(claude.mode) + mult + (fivePct >= 0 ? " · " + pctText(fivePct) : "")
      }
      return fiveStr
    }
    return fiveStr
  }

  readonly property color barLabelColor: {
    if (buddySettings.barStyle === "live" && claude.mode === "waiting") return Commons.Color.urgent
    if (buddySettings.barStyle === "live" && claude.busy) return Commons.Color.accent
    if (barPrimaryPct >= 80 || runningOut || (fivePct < 0 && weekAhead)) return Commons.Color.urgent
    if (barPrimaryPct >= 60) return Commons.Color.warning
    return fg
  }

  property var pendingFocusPids: []
  function focusActiveSession() {
    if (!claude.pids || !claude.pids.length) return
    pendingFocusPids = claude.pids
    Hyprland.refreshToplevels()
    focusSessionTimer.restart()
  }
  Timer {
    id: focusSessionTimer
    interval: 150
    onTriggered: {
      var list = Hyprland.toplevels ? Hyprland.toplevels.values : []
      for (var p = 0; p < root.pendingFocusPids.length; p++) {
        var best = null, bestOrder = 1e9
        for (var i = 0; i < list.length; i++) {
          var ipc = list[i] ? list[i].lastIpcObject : null
          if (!ipc || Number(ipc.pid) !== root.pendingFocusPids[p]) continue
          var order = ipc.focusHistoryID !== undefined ? Number(ipc.focusHistoryID) : 9999
          if (order < bestOrder) { best = ipc; bestOrder = order }
        }
        if (best) {
          var address = String(best.address || "")
          if (/^0x[0-9a-f]+$/i.test(address))
            Hyprland.dispatch('hl.dsp.focus({window = hl.get_window("address:' + address + '")})')
          return
        }
      }
    }
  }

  function planName() {
    var p = String(account.subscriptionType || account.planTier || "").slice(0, 30)
    return p ? strings.t("plan").arg(p.charAt(0).toUpperCase() + p.slice(1)) : "Claudito"
  }

  // ---------- Data ----------
  function refresh(forceCheck) {
    if (!usageProc.running) usageProc.running = true
    if ((forceCheck || !root.connected) && !checkProc.running) checkProc.running = true
  }

  function connectClaude() {
    connectError = ""
    if (!connectProc.running) connectProc.running = true
  }

  // Answering permission requests from here: the setting, and the hook that waits.
  function setAnswer(on) {
    if (answerProc.running) return
    connectError = ""
    answerProc.on = on
    answerProc.command = ["/bin/bash", setupScript, "--answer", on ? "on" : "off"]
    answerProc.running = true
  }
  Process {
    id: answerProc
    property bool on: false
    onExited: function(code) { if (code === 0) buddySettings.set("answer", answerProc.on) }
  }

  // Is Claude Code hooked up? ./setup --check exits 0 when it is.
  Process {
    id: checkProc
    command: ["/bin/bash", root.setupScript, "--check"]
    onExited: function(code) { root.connected = code === 0 }
  }

  Process {
    id: connectProc
    command: ["/bin/bash", root.setupScript]
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.connectError = String(text || "").trim().slice(0, 160)
    }
    onExited: function(code) { root.refresh(true) }
  }

  Process {
    id: usageProc
    command: ["/usr/bin/python3", "-B", root.backend]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var parsed = JSON.parse(text)
          if (parsed && typeof parsed === "object") { root.usage = parsed; root.backendError = "" }
        } catch (e) {
          root.backendError = "bad"
        }
      }
    }
    onExited: function(code) { if (code !== 0) root.backendError = code === 2 ? "missing" : "failed" }
  }

  // Open, the card refreshes every 5s. Closed, only the primary bar polls
  // (when statusline.json changes, at most every 10s, or every 5 minutes) and
  // writes usage.json, which every bar's LiveFile picks up without extra processes.
  Timer {
    interval: root.opened ? 5000 : 300000
    running: root.opened || root.primaryBar
    repeat: true
    triggeredOnStart: true
    onTriggered: { root.now = Date.now() / 1000; root.refresh() }
  }
  Timer {
    id: statuslineDebounce
    interval: 10000
    onTriggered: root.refresh()
  }
  LiveFile {
    path: claude.runtimeDir + "/claudito/statusline.json"
    retryInterval: 60000
    onUpdated: if (exists && root.primaryBar && !root.opened && !statuslineDebounce.running) statuslineDebounce.start()
  }
  LiveFile {
    id: usageFile
    path: claude.runtimeDir + "/claudito/usage.json"
    retryInterval: 60000
    onUpdated: {
      if (!exists) return
      try {
        var parsed = JSON.parse(usageFile.text)
        if (parsed && typeof parsed === "object") { root.usage = parsed; root.backendError = "" }
      } catch (e) {}
    }
  }
  // The clock limits are judged against: every second while open, every
  // minute while closed ONLY if a limit window is active.
  Timer {
    interval: root.opened ? 1000 : 60000
    running: root.opened || root.fivePct > 0 || root.weekPct > 0
    repeat: true
    onTriggered: root.now = Date.now() / 1000
  }

  // Keyboard cursor over the active tab's controls: j/k walk rows, h/l walk choices, 1-3 switch tabs.
  property string focusSection: "period"
  property int selectedIndex: 0
  property bool cursorActive: false
  readonly property var sections: {
    var list = !connected ? ["connect"] : []
    if (activeTab === "now" && claude.asking) list.push("ask")
    if (activeTab === "now") return list.concat(canFocusSession ? ["focusSession", "web"] : ["web"])
    if (activeTab === "activity") return list.concat(["period", "web"])
    return list.concat(["buddy", "onTop", "monitor", "corner", "size",
                        "barStyle", "skin", "caption", "captionAuto",
                        "season", "wearHat", "wearOutfit", "wearFestive", "notifyWaiting", "answer", "notifyDone",
                        "notifyLimit", "sounds", "respectQuiet", "hideInGames", "fetchLimits"])
  }
  onActiveTabChanged: {
    if (sections.indexOf(focusSection) < 0 && sections.length > 0) {
      focusSection = sections[0]
      selectedIndex = -1
    }
  }

  function moveCursor(dy) {
    var i = Math.max(0, sections.indexOf(focusSection))
    focusSection = sections[Math.max(0, Math.min(sections.length - 1, i + dy))]
    if (focusSection === "period") selectedIndex = period
    else if (focusSection === "corner") selectedIndex = buddySettings.corners.indexOf(buddySettings.corner)
    else if (focusSection === "monitor") selectedIndex = Math.max(0, monitorIndex())
    else if (focusSection === "size") selectedIndex = buddySettings.sizes.indexOf(buddySettings.size)
    else if (focusSection === "season") selectedIndex = buddySettings.seasons.indexOf(buddySettings.season)
    else if (focusSection === "barStyle") selectedIndex = buddySettings.barStyles.indexOf(buddySettings.barStyle)
    else if (focusSection === "skin") selectedIndex = buddySettings.skins.indexOf(buddySettings.skin)
    else if (focusSection === "caption") selectedIndex = buddySettings.captions.indexOf(buddySettings.caption)
    else selectedIndex = -1
  }

  function moveCursorH(dx) {
    var count = focusSection === "ask" ? 2 : focusSection === "period" ? 3 : focusSection === "corner" ? 4 : focusSection === "size" ? 3
      : focusSection === "season" ? buddySettings.seasons.length
      : focusSection === "barStyle" ? buddySettings.barStyles.length
      : focusSection === "skin" ? buddySettings.skins.length
      : focusSection === "caption" ? buddySettings.captions.length
      : focusSection === "monitor" ? Quickshell.screens.length + 1 : 0
    if (count > 0) selectedIndex = (Math.max(0, selectedIndex) + dx + count) % count
  }

  function activateCursor() {
    if (focusSection === "period") period = selectedIndex
    else if (focusSection === "answer") setAnswer(!buddySettings.answer)
    else if (focusSection === "ask") {   // only with one of the two picked
      if (cursorActive && (selectedIndex === 0 || selectedIndex === 1)) claude.reply(selectedIndex === 0)
    }
    else if (["buddy", "onTop", "wearHat", "wearOutfit", "wearFestive", "notifyWaiting", "notifyDone",
              "notifyLimit", "captionAuto", "sounds", "respectQuiet", "hideInGames", "fetchLimits"].indexOf(focusSection) >= 0)
      buddySettings.set(focusSection, !buddySettings[focusSection])
    else if (focusSection === "barStyle") buddySettings.set("barStyle", buddySettings.barStyles[selectedIndex])
    else if (focusSection === "skin") buddySettings.set("skin", buddySettings.skins[selectedIndex])
    else if (focusSection === "caption") buddySettings.set("caption", buddySettings.captions[selectedIndex])
    else if (focusSection === "season") buddySettings.set("season", buddySettings.seasons[selectedIndex])
    else if (focusSection === "corner") buddySettings.set("corner", buddySettings.corners[selectedIndex])
    else if (focusSection === "size") buddySettings.set("size", buddySettings.sizes[selectedIndex])
    else if (focusSection === "monitor") buddySettings.set("monitor", monitorName(selectedIndex))
    else if (focusSection === "focusSession") { focusActiveSession(); close() }
    else if (focusSection === "web") openUsage()
    else if (focusSection === "connect") connectClaude()
  }

  // The screen pills: one per screen, then "All". Which one is on: the
  // chosen screen, "All", or the first screen if the chosen one is gone.
  function monitorIndex() {
    var screens = Quickshell.screens
    if (buddySettings.monitor === "*") return screens.length
    for (var i = 0; i < screens.length; i++)
      if (screens[i].name === buddySettings.monitor) return i
    return 0
  }

  function monitorName(index) {
    var screens = Quickshell.screens
    return index < screens.length && screens[index] ? screens[index].name : "*"
  }

  function hoverCursor(section, index) {
    focusSection = section
    selectedIndex = index
  }

  function openUsage() {
    Qt.openUrlExternally("https://claude.ai/settings/usage")
    root.close()
  }

  onOpenedChanged: {
    if (opened) {
      cursorActive = false
      showEmail = false
      now = Date.now() / 1000
      refresh()
    }
  }

  // ---------- Bar button ----------
  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    active: buddySettings.barStyle === "live" && claude.mode === "waiting"
    fixedWidth: vertical ? -1 : barRow.implicitWidth + Style.space(12)
    fixedHeight: vertical ? barRow.implicitHeight + Style.space(10) : -1
    tooltipText: root.plainTip(strings.t("tooltip").arg(root.limitText(root.five)).arg(root.limitText(root.week))
      + (root.fiveForecast ? "\n" + root.forecastText(root.fiveForecast) : "")
      + "\n" + claude.label
      + "\n" + strings.t(root.canFocusSession ? "tooltip.clicksSession" : "tooltip.clicksIdle"))
    onPressed: function(b) {
      if (b === Qt.RightButton) {
        if (root.canFocusSession) root.focusActiveSession()
        else buddySettings.set("buddy", !buddySettings.buddy)
      } else if (b === Qt.MiddleButton) {
        root.refresh(true)
        Quickshell.execDetached(["omarchy-shell", "-q", "corico.claudito", "poke"])
      } else {
        root.toggle()
      }
    }

    Row {
      id: barRow
      anchors.centerIn: parent
      spacing: Style.space(4)
      scale: button.pressScale

      Item {
        width: 16
        height: mini.gh
        anchors.verticalCenter: parent.verticalCenter

        MiniClaudito {
          id: mini
          width: 16
          height: gh
          mood: root.mood
          badge: claude.mode === "waiting"
          clothes: Mini.clothes(root.seasonHat, root.seasonOutfit, root.miniWorkHat)
          headRoom: Mini.hasHat(root.seasonHat, root.miniWorkHat) ? 3 : 0
          colors: root.skinColors
          // A one-pixel hop while Claude Code is working.
          y: claude.busy && hop.on && Style.duration(100) > 0 ? -1 : 0
        }
        Timer {
          id: hop
          property bool on: false
          interval: 260
          repeat: true
          running: claude.busy && !Style.reduceMotion
          onTriggered: on = !on
          onRunningChanged: if (!running) on = false
        }
      }

      Text {
        visible: root.barLabelText !== "" && !(root.bar && root.bar.vertical)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.barLabelText
        color: root.barLabelColor
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        font.bold: root.barPrimaryPct >= 60 || root.runningOut || (buddySettings.barStyle === "live" && claude.mode === "waiting")
        renderType: Text.NativeRendering
      }
    }

    // Subtle 2 px progress underline in Dual bar style.
    Rectangle {
      visible: buddySettings.barStyle === "dual" && root.barPrimaryPct >= 0 && !(root.bar && root.bar.vertical)
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.leftMargin: Style.space(5)
      anchors.rightMargin: Style.space(5)
      anchors.bottomMargin: 1
      height: 2
      radius: 1
      color: Commons.Util.alpha(root.fg, 0.14)

      Rectangle {
        height: parent.height
        radius: 1
        width: Math.max(2, Math.round(parent.width * Math.max(0, Math.min(100, root.barPrimaryPct)) / 100))
        color: root.barPrimaryPct >= 80 || root.runningOut || (root.fivePct < 0 && root.weekAhead) ? Commons.Color.urgent
          : root.barPrimaryPct >= 60 ? Commons.Color.warning : Commons.Color.accent
        Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
      }
    }
  }

  // ---------- Panel ----------
  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(420))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(760))

    content: PanelKeyCatcher {
      implicitHeight: panelColumn.implicitHeight
      anchors.fill: parent
      onMoveRequested: function(dx, dy) {
        if (!root.cursorActive) { root.cursorActive = true; root.moveCursor(0); return }
        if (dy !== 0) root.moveCursor(dy)
        else if (dx !== 0) root.moveCursorH(dx)
      }
      onActivateRequested: if (root.cursorActive) root.activateCursor()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(t, modifiers) {
        if (modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
        if (t === "1") root.activeTab = "now"
        else if (t === "2") root.activeTab = "activity"
        else if (t === "3") root.activeTab = "buddy"
      }

      ScrollView {
        id: scrollArea
        anchors.fill: parent
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: panelColumn.implicitHeight > height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff

        Column {
          id: panelColumn
          width: scrollArea.availableWidth
          spacing: Style.space(12)

          // ---------- Hero: live buddy, account & Dual-Arc 5h/7d quota ----------
          HeroSection {
            plugin: root
          }

          // ---------- Tabs (1: Now · 2: Activity); 3 or the gear opens the buddy ----------
          Row {
            id: tabBar
            visible: root.activeTab !== "buddy"
            width: parent.width
            spacing: Style.spacing.xs
            readonly property real tabW: Math.floor((width - spacing) / 2)

            Repeater {
              model: [
                { id: "now",      label: "◈ " + strings.t("tab.now") },
                { id: "activity", label: "󰄪 " + strings.t("tab.activity") }
              ]
              Button {
                required property var modelData
                width: tabBar.tabW
                text: modelData.label
                fontSize: Style.font.caption
                foreground: root.fg
                accent: Commons.Color.accent
                fontFamily: root.fontFamily
                bordered: true
                selected: root.activeTab === modelData.id
                horizontalPadding: Style.space(6)
                verticalPadding: Style.space(5)
                onClicked: root.activeTab = modelData.id
              }
            }
          }

          // ---------- Not connected to Claude Code yet ----------
          ConnectSection {
            plugin: root
          }

          PlainLabel {
            plugin: root
            visible: root.backendError !== ""
            text: root.backendError === "missing" ? strings.t("error.missing") : strings.t("error.failed")
            color: Commons.Color.urgent
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
            width: parent.width
          }

          // ==================== TAB 1: NOW (Limits + Current Session) ====================
          Column {
            visible: root.activeTab === "now"
            width: parent.width
            spacing: Style.space(12)

            AskSection { plugin: root; claude: root.claudeState }
            LimitsSection { plugin: root }
            PanelSeparator { foreground: root.fg }
            SessionSection { plugin: root }
          }

          // ==================== TAB 2: ACTIVITY (Usage + Calendar + Streak + Achievements) ====================
          Column {
            visible: root.activeTab === "activity"
            width: parent.width
            spacing: Style.space(12)

            UsageSection { plugin: root }
            PanelSeparator { visible: !!root.act; foreground: root.fg }
            ActivitySection { plugin: root }
          }

          // ==================== BUDDY SETTINGS, behind the gear ====================
          Column {
            visible: root.activeTab === "buddy"
            width: parent.width
            spacing: Style.space(12)

            PlainLabel {
              plugin: root
              text: "󰚩  " + strings.t("buddy.settings")
              font.pixelSize: Style.font.caption
              font.bold: true
              color: root.dim
              width: parent.width
            }

            BuddySection { plugin: root }
            PanelSeparator { foreground: root.fg }
            LookSection { plugin: root }
            PanelSeparator { foreground: root.fg }
            SeasonSection { plugin: root }
            PanelSeparator { foreground: root.fg }
            NotifySection { plugin: root }
          }

          // ---------- The account, at the foot of Now ----------
          Column {
            visible: root.activeTab === "now" && (!!root.account.email || !!root.account.loginExpiresAt)
            width: parent.width
            spacing: Style.space(2)

            PlainLabel {
              plugin: root
              visible: !!root.account.email
              text: root.showEmail ? String(root.account.email || "") : root.maskEmail(root.account.email)
              color: root.dim
              font.pixelSize: Style.font.caption
              horizontalAlignment: Text.AlignHCenter
              elide: Text.ElideMiddle
              width: parent.width

              MouseArea {
                id: emailMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.showEmail = !root.showEmail
                PanelToolTip {
                  visible: emailMouse.containsMouse
                  text: root.showEmail ? strings.t("hideEmail") : strings.t("showEmail")
                  fontFamily: root.fontFamily
                }
              }
            }
            PlainLabel {
              plugin: root
              visible: !!root.account.loginExpiresAt
              text: root.account.loginExpiresAt
                ? strings.t("loginUntil").arg(new Date(root.account.loginExpiresAt).toLocaleDateString(Qt.locale(Commons.I18n.formatLocale), "d MMM yyyy"))
                : ""
              color: root.dim
              font.pixelSize: Style.font.caption
              horizontalAlignment: Text.AlignHCenter
              width: parent.width
            }
          }

          Button {
            visible: root.activeTab !== "buddy"
            anchors.horizontalCenter: parent.horizontalCenter
            text: "󰖟  " + strings.t("openUsage")
            fontSize: Style.font.caption
            foreground: root.fg
            fontFamily: root.fontFamily
            bordered: true
            hasCursor: root.cursorActive && root.focusSection === "web"
            onClicked: root.openUsage()
            onHovered: function(isHovered) { if (isHovered) root.hoverCursor("web", -1) }
          }

          Item { width: parent.width; height: Style.space(2) }
        }
      }
    }
  }

  // ---------- Building blocks ----------
}
