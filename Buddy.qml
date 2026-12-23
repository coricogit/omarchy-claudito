import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

import "code/plain.js" as Plain
import "code/skins.js" as Skins
import "ui"

// Claudito on the desktop: a small layer-shell window in a corner of the
// chosen screen (the first one unless picked in the bar panel), or of every
// screen. It sits under your windows like a desktop widget, or above
// them if you turn that on in the bar panel.
//
// The Claudito of the session that matters most stands in the corner, with a
// speech bubble over its head (or the classic caption under it). Its
// subagents follow it as little Clauditos and the other awake sessions stand
// further out, away from the corner. Clicking one of those, or the main one
// while it waits for you or has just finished, brings that session's window
// to the front. Only the Clauditos take clicks; the rest of the window lets
// them through.
Scope {
  id: root

  property var shell: null
  property var manifest: null

  ClauditoState { id: claude }
  BuddySettings { id: settings }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property string season: settings.seasonFor(claude.season, claude.holiday)
  readonly property string seasonHat: settings.wearHat ? season : ""
  readonly property string seasonOutfit: settings.wearOutfit ? season : ""
  readonly property var skinColors: Skins.colors(settings.skin, Skins.hexOf(Commons.Color.accent))

  // ---------- Do not disturb ----------
  // The notification daemon keeps it in quiet.json; with it on (and
  // respectQuiet), Claudito hides and makes no sound or notification.
  property bool dnd: false
  readonly property bool quiet: settings.respectQuiet && dnd
  // The daemon replaces quiet.json atomically; LiveFile follows that without
  // polling, and only looks again every 5 s while the file doesn't exist.
  LiveFile {
    id: quietFile
    path: Quickshell.env("HOME") + "/.local/state/omarchy/notifications/quiet.json"
    onUpdated: {
      var q = null
      try { q = JSON.parse(quietFile.text) } catch (e) { q = null }
      root.dnd = !!(q && q.dnd === true)
    }
  }

  // ---------- What Claude Code is doing ----------
  // claudito-watch works it out for this and the bar widget, and says when
  // something deserves a notification or a sound.
  Process {
    id: watcher
    command: ["/usr/bin/python3", "-B", String(Qt.resolvedUrl("claudito-watch")).replace(/^file:\/\//, "")]
    running: true
    stdout: SplitParser { onRead: function(line) { root.notify(line) } }
    stderr: SplitParser { onRead: function(line) { console.warn("claudito-watch:", line.slice(0, 200)) } }
    onExited: restartWatcher.start()
  }
  Timer { id: restartWatcher; interval: 5000; onTriggered: watcher.running = true }

  // Untrusted text: one line and short. The body goes through Plain.plain too.
  function oneLine(value, limit) { return String(value || "").replace(/\s+/g, " ").trim().slice(0, limit) }

  function duration(seconds) {
    seconds = Math.floor(seconds)
    var h = Math.floor(seconds / 3600), m = Math.floor(seconds % 3600 / 60), s = seconds % 60
    if (h > 0) return strings.t("dur.hm").arg(h).arg(m)
    if (m > 0) return strings.t("dur.ms").arg(m).arg(s)
    return strings.t("dur.s").arg(s)
  }

  function notify(line) {
    var n
    try { n = JSON.parse(line) } catch (e) { return }
    if (!n || root.quiet) return
    if (n.kind === "chime") {
      if (settings.sounds && (n.sound === "waiting" || n.sound === "done"))
        Quickshell.execDetached(["pw-play", claude.runtimeDir + "/claudito/sound-" + n.sound + ".wav"])
      return
    }
    if (n.kind === "limit") {
      if (settings.notifyLimit) root.notifyLimit(n)
      return
    }
    if (n.kind === "weekLimit") {
      if (settings.notifyLimit) root.notifyWeek(n)
      return
    }
    if (n.kind !== "waiting" && n.kind !== "done") return
    var waiting = n.kind === "waiting"
    if (!(waiting ? settings.notifyWaiting : settings.notifyDone)) return
    var title = strings.t(waiting ? "notify.waiting" : "notify.done")
    var text
    if (waiting) {
      // A permission request says which tool; a question, only that it waits.
      var detail = oneLine(n.detail, 80), tool = oneLine(n.tool, 40)
      text = detail ? (tool ? tool + ": " : "") + detail : strings.t("notify.waitingText")
    } else {
      text = strings.t("notify.doneText").arg(duration(Number(n.seconds) || 0))
    }
    var project = oneLine(n.project, 60)
    if (project) title += " · " + project
    // Out after 5 seconds (the shell keeps higher urgencies up for longer) and,
    // being transient, also out of the history.
    Quickshell.execDetached(["omarchy-notification-send", "--app-name", "Claudito", "-g", "󰚩",
                             "-u", "low", "-t", "5000", "--transient", Plain.plain(title), Plain.plain(text)])
  }

  // Once per 5-hour window: when the pace would reach the limit before it
  // resets, or at 90 %. Normal urgency, and kept in the history.
  function notifyLimit(n) {
    var hhmm = function(t) {
      return new Date(t * 1000).toLocaleTimeString(Qt.locale(Commons.I18n.formatLocale), "HH:mm")
    }
    var pct = Math.max(0, Math.min(100, Math.round(Number(n.pct) || 0)))
    var resets = Number(n.resetsAt) || 0
    var at = Number(n.at) || 0
    if (resets <= 0) return
    var text = at > 0
      ? strings.t("notify.limitPace").arg(hhmm(at)).arg(hhmm(resets))
      : strings.t("notify.limitPct").arg(Commons.I18n.formatNumber(pct)).arg(hhmm(resets))
    Quickshell.execDetached(["omarchy-notification-send", "--app-name", "Claudito", "-g", "󰚩",
                             "-u", "normal", strings.t("notify.limit"), text])
  }

  // The week goes faster than an even pace to its reset.
  function notifyWeek(n) {
    var resets = Number(n.resetsAt) || 0
    if (resets <= 0) return
    var when = new Date(resets * 1000).toLocaleString(Qt.locale(Commons.I18n.formatLocale), "ddd HH:mm")
    var fmt = function(v) { return Commons.I18n.formatNumber(Math.max(0, Math.round(Number(v) || 0))) }
    Quickshell.execDetached(["omarchy-notification-send", "--app-name", "Claudito", "-g", "󰚩",
                             "-u", "normal", strings.t("notify.week"),
                             strings.t("notify.weekText").arg(fmt(n.pct)).arg(fmt(n.ahead)).arg(when).arg(fmt(n.perDay))])
  }

  // ---------- Going to a session's window ----------
  // pids: the session's process, then its parents. The first one that owns a
  // window wins (the terminal, or the desktop app); of several, the one you
  // were in last. Windows are named by address, never by class or title.
  property var pendingPids: []
  function focusSession(pids) {
    if (!pids || !pids.length) return
    pendingPids = pids
    Hyprland.refreshToplevels()
    focusLater.restart()
  }
  Timer {
    id: focusLater
    interval: 150
    onTriggered: {
      var list = Hyprland.toplevels ? Hyprland.toplevels.values : []
      for (var p = 0; p < root.pendingPids.length; p++) {
        var best = null, bestOrder = 1e9
        for (var i = 0; i < list.length; i++) {
          var ipc = list[i] ? list[i].lastIpcObject : null
          if (!ipc || Number(ipc.pid) !== root.pendingPids[p]) continue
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

  // Hyprland's window list does not follow fullscreen, a window's tags or a
  // move between workspaces on its own.
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var name = event ? String(event.name) : ""
      if (["fullscreen", "openwindow", "movewindowv2", "changefloatingmode"].indexOf(name) >= 0)
        Hyprland.refreshToplevels()
    }
  }

  // A game on the monitor's visible workspace, full screen or not: Omarchy
  // tags game windows "game" (Steam and Proton games, and others it knows).
  function gameOn(screen) {
    if (!settings.hideInGames) return false
    var monitor = Hyprland.monitorFor(screen)
    var workspace = monitor ? monitor.activeWorkspace : null
    if (!workspace) return false
    var list = Hyprland.toplevels && Hyprland.toplevels.values ? Hyprland.toplevels.values : []
    for (var i = 0; i < list.length; i++) {
      var ipc = list[i] && list[i].workspace && list[i].workspace.id === workspace.id ? list[i].lastIpcObject : null
      var tags = ipc && Array.isArray(ipc.tags) ? ipc.tags : []
      for (var j = 0; j < tags.length; j++)
        if (String(tags[j]).replace(/\*$/, "") === "game" && !ipc.hidden) return true
    }
    return false
  }

  function fullscreenOn(screen) {
    var monitor = Hyprland.monitorFor(screen)
    var workspace = monitor ? monitor.activeWorkspace : null
    if (!workspace) return false
    var list = Hyprland.toplevels && Hyprland.toplevels.values ? Hyprland.toplevels.values : []
    for (var i = 0; i < list.length; i++) {
      var ipc = list[i] && list[i].workspace && list[i].workspace.id === workspace.id ? list[i].lastIpcObject : null
      if (ipc && (Number(ipc.fullscreen) & 2) !== 0) return true
    }
    return false
  }

  // ---------- Sizes ----------
  readonly property real scaleFactor: settings.size === "small" ? 0.7 : settings.size === "large" ? 1.4 : 1
  // One pixel of the main Claudito, of the other sessions and of subagents.
  readonly property real p: 3 * scaleFactor
  readonly property real pc: p * 0.75
  readonly property real pm: p * 0.6
  readonly property int buddyWidth: Math.round(60 * p)
  readonly property int buddyHeight: Math.round(50 * p)
  readonly property bool bubbleStyle: settings.caption !== "classic"

  // Caption: always, or only for a few seconds when something happens.
  property bool recent: true
  Connections {
    target: claude
    function onLabelChanged() { root.recent = true; quietCaption.restart() }
  }
  Timer { id: quietCaption; interval: 6000; running: true; onTriggered: root.recent = false }

  ShellIpc {
    target: "corico.claudito"
    function show(): void { settings.set("buddy", true) }
    function hide(): void { settings.set("buddy", false) }
    function toggle(): void { settings.set("buddy", !settings.buddy) }
    function poke(): void {
      var windows = buddies.instances
      for (var i = 0; i < windows.length; i++) windows[i].poke()
    }
    // A screen name (see hyprctl monitors), or "all" for every screen.
    function monitor(name: string): void { settings.set("monitor", name === "all" ? "*" : name) }
  }

  // Every screen for "*", else the chosen one, or the first one if it isn't
  // connected.
  readonly property var targetScreens: {
    var screens = Quickshell.screens
    if (settings.monitor === "*") return screens.slice()
    for (var i = 0; i < screens.length; i++)
      if (screens[i].name === settings.monitor) return [screens[i]]
    return screens.length > 0 ? [screens[0]] : []
  }
  readonly property string targetKey: targetScreens.map(function(s) { return s.name }).join(",")

  // A layer-shell surface keeps the layer and screen it was created on, so
  // moving the buddy above or below windows, or to another screen, means
  // building the window again.
  property bool rebuilding: false
  Connections {
    target: settings
    function onOnTopChanged() { root.rebuilding = true; rebuild.restart() }
  }
  onTargetKeyChanged: { rebuilding = true; rebuild.restart() }
  Timer { id: rebuild; interval: 700; onTriggered: root.rebuilding = false }

  Variants {
    id: buddies
    model: settings.loaded && settings.buddy && !root.rebuilding ? root.targetScreens : []

    PanelWindow {
      id: window
      required property var modelData
      screen: modelData
      color: "transparent"

      readonly property bool atTop: settings.corner.indexOf("top") === 0
      readonly property bool atLeft: settings.corner.indexOf("left") > 0

      anchors.top: atTop
      anchors.bottom: !atTop
      anchors.left: atLeft
      anchors.right: !atLeft
      margins.top: Style.space(18)
      margins.bottom: Style.space(18)
      margins.left: Style.space(18)
      margins.right: Style.space(18)

      // ---------- Layout ----------
      // From the corner outwards: the main Claudito, its subagents right
      // behind it, then the other sessions. The window grows away from the
      // corner, so the main one stays put while others come and go.
      readonly property var others: claude.others
      readonly property var agents: claude.agents
      readonly property int slotW: Math.max(root.buddyWidth, Math.round(Style.space(200) * Math.min(1, root.scaleFactor)))
      readonly property int otherW: Math.round(44 * root.pc)
      readonly property int miniW: Math.round(32 * root.pm)
      readonly property int othersW: others.length * otherW + (claude.moreOthers ? 24 : 0)
      readonly property int minisW: agents.length ? Math.min(agents.length, 3) * miniW + (agents.length > 3 ? 24 : 0) : 0
      readonly property int sideW: othersW + minisW
      // x of the main slot, and the direction "outwards" (-1 to the left).
      readonly property int mainX: atLeft ? 0 : pad + sideW
      // While it asks for a permission the bubble needs room to show all of it.
      readonly property bool asking: bubbleStyle && claude.asking && !covered
      readonly property int askW: Style.space(340)
      readonly property int pad: atLeft ? 0 : implicitWidth - sideW - slotW
      readonly property int outward: atLeft ? 1 : -1
      readonly property int mainCenterX: mainX + slotW / 2
      readonly property int topArea: bubbleStyle ? bubble.height + Style.space(10) : (atTop ? caption.height + Style.space(6) : 0)
      readonly property int baseY: topArea + root.buddyHeight
      readonly property int bottomArea: bubbleStyle ? (others.length ? 18 : 4) : (atTop ? 0 : caption.height + Style.space(6))
      readonly property bool bubbleStyle: root.bubbleStyle

      implicitWidth: Math.max(sideW + slotW, asking ? askW : 0)
      implicitHeight: topArea + root.buddyHeight + bottomArea

      // Normal keeps it clear of the bar's exclusive zone.
      exclusionMode: ExclusionMode.Normal
      exclusiveZone: 0
      WlrLayershell.namespace: "claudito"
      WlrLayershell.layer: settings.onTop ? WlrLayer.Top : WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      // A full-screen window or a game covers it, or Do not disturb asks for
      // quiet: hide, so that it neither draws nor takes clicks meant for others.
      readonly property bool covered: root.fullscreenOn(modelData) || root.gameOn(modelData) || root.quiet
      readonly property bool captionShown: !settings.captionAuto || root.recent || buddyMouse.containsMouse
        || ["waiting", "done", "oops"].indexOf(claude.mode) >= 0 || claude.limitReached

      mask: covered ? nothing : clickable
      Region {
        id: clickable
        item: buddy
        Region { item: othersRow }
        Region { item: askArea }
      }
      Region { id: nothing }

      function poke() { pokeAnim.restart() }

      // ---------- The other sessions ----------
      Item {
        id: othersRow
        visible: !window.covered
        x: window.atLeft ? window.slotW + window.minisW : window.pad
        y: window.baseY - Math.round(50 * root.pc)
        width: window.othersW
        height: Math.round(50 * root.pc) + 16

        Repeater {
          model: window.others
          Item {
            required property var modelData
            required property int index
            // The one closest to the main Claudito first.
            readonly property int slot: window.atLeft ? index : window.others.length - 1 - index
            x: (window.atLeft ? 0 : (claude.moreOthers ? 24 : 0)) + slot * window.otherW - Math.round(8 * root.pc)
            width: Math.round(60 * root.pc)
            height: parent.height

            Character {
              width: Math.round(60 * root.pc)
              height: Math.round(50 * root.pc)
              mode: modelData.mode
              hat: claude.hatOf(modelData.mode, modelData.resume)
              seasonHat: root.seasonHat
              seasonOutfit: root.seasonOutfit
              colors: root.skinColors
            }
            Rectangle {
              anchors.horizontalCenter: parent.horizontalCenter
              y: Math.round(50 * root.pc) - 2
              width: Math.min(parent.width, tag.implicitWidth + 10)
              height: tag.implicitHeight + 2
              radius: Style.cornerRadius > 0 ? 3 : 0
              color: modelData.mode === "waiting" ? Commons.Color.urgent : Commons.Util.alpha(Commons.Color.background, 0.8)
              Text {
                id: tag
                anchors.centerIn: parent
                width: parent.width - 10
                textFormat: Text.PlainText
                text: modelData.project || "?"
                color: modelData.mode === "waiting" ? Commons.Color.background : Commons.Color.foreground
                font.family: Style.font.family
                font.pixelSize: Style.font.caption
                font.bold: modelData.mode === "waiting"
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
              }
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: root.focusSession(modelData.pids)
            }
          }
        }
        Text {
          visible: claude.moreOthers > 0
          x: window.atLeft ? window.others.length * window.otherW : 0
          y: parent.height - 16 - height
          textFormat: Text.PlainText
          text: "+" + claude.moreOthers
          color: Commons.Color.foreground
          style: Text.Outline
          styleColor: Commons.Util.alpha(Commons.Color.background, 0.7)
          font.family: Style.font.family
          font.bold: true
          font.pixelSize: Style.font.bodySmall
        }
      }

      // ---------- The buddy ----------
      Character {
        id: buddy
        x: window.mainX + (window.slotW - width) / 2
        y: window.topArea
        width: root.buddyWidth
        height: root.buddyHeight
        mode: claude.shownMode
        hat: claude.shownMode === "sleep" ? "nightcap" : claude.hat
        seasonHat: root.seasonHat
        seasonOutfit: root.seasonOutfit
        colors: root.skinColors
        limitPercent: claude.limitPct >= 0 && (claude.limitPct >= 80 || buddyMouse.containsMouse) ? claude.limitPct : -1
        visible: !window.covered

        MouseArea {
          id: buddyMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            window.poke()
            if (claude.mode === "waiting" || claude.mode === "done") root.focusSession(claude.pids)
          }
        }

        SequentialAnimation {
          id: pokeAnim
          NumberAnimation { target: buddy; property: "scale"; to: 1.1; duration: Style.duration(120); easing.type: Easing.OutCubic }
          NumberAnimation { target: buddy; property: "scale"; to: 1; duration: Style.duration(220); easing.type: Easing.OutCubic }
        }
      }

      // ---------- Its subagents ----------
      Repeater {
        model: window.covered ? [] : window.agents.slice(0, 3)
        Character {
          required property var modelData
          required property int index
          // The first one right behind the captain, the others further out.
          x: window.atLeft
             ? buddy.x + buddy.width - Math.round(12 * root.p) + index * window.miniW
             : buddy.x + Math.round(12 * root.p) - (index + 1) * window.miniW - Math.round(16 * root.pm)
          y: window.baseY - height
          width: Math.round(60 * root.pm)
          height: Math.round(50 * root.pm)
          mode: modelData.mode
          hat: claude.hatOf(modelData.mode, "")
          colors: root.skinColors
          opacity: 0
          Component.onCompleted: opacity = 1
          Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
        }
      }
      Text {
        visible: !window.covered && window.agents.length > 3
        x: window.atLeft ? window.slotW + window.minisW - 22 : window.pad + window.othersW + 2
        y: window.baseY - 20
        textFormat: Text.PlainText
        text: "+" + (window.agents.length - 3)
        color: Commons.Color.foreground
        style: Text.Outline
        styleColor: Commons.Util.alpha(Commons.Color.background, 0.7)
        font.family: Style.font.family
        font.bold: true
        font.pixelSize: Style.font.bodySmall
      }

      // ---------- Speech bubble (or wooden sign with the summary) ----------
      Item {
        id: bubble
        visible: window.bubbleStyle && window.captionShown && !window.covered && claude.label !== ""
        readonly property int b: 3
        readonly property bool sign: claude.summary
        readonly property color fill: sign ? "#4A3424" : "#FFFDF8"
        readonly property color ink: sign ? "#24170E" : "#1A1A1A"
        readonly property color textColor: sign ? "#FFE8C2" : "#1A1A1A"
        // Measured on unsized copies: the shown texts take their width from
        // the bubble, so reading their implicitWidth made a binding loop.
        width: window.asking ? window.askW : Math.min(window.slotW - 8, Math.max(labelMeasure.implicitWidth,
                                                    bubbleSub.visible ? subMeasure.implicitWidth : 0,
                                                    bubbleAskBox.visible ? askMeasure.implicitWidth + 12 : 0) + 22)
        height: bubbleCol.implicitHeight + 12
        x: window.asking ? (window.atLeft ? 0 : window.implicitWidth - width) : window.mainCenterX - width / 2
        y: 0

        Text {
          id: labelMeasure
          visible: false
          textFormat: Text.PlainText
          text: bubbleLabel.text
          font: bubbleLabel.font
        }
        Text {
          id: askMeasure
          visible: false
          textFormat: Text.PlainText
          text: bubbleAsk.text
          font: bubbleAsk.font
        }
        Text {
          id: subMeasure
          visible: false
          textFormat: Text.PlainText
          text: bubbleSub.text
          font: bubbleSub.font
          lineHeight: bubbleSub.lineHeight
        }

        Rectangle { x: bubble.b; width: parent.width - 2 * bubble.b; height: parent.height; color: bubble.ink }
        Rectangle { y: bubble.b; width: parent.width; height: parent.height - 2 * bubble.b; color: bubble.ink }
        Rectangle { x: bubble.b; y: bubble.b; width: parent.width - 2 * bubble.b; height: parent.height - 2 * bubble.b; color: bubble.fill }
        // Stepped tail pointing down at the head.
        Item {
          visible: !bubble.sign
          x: window.mainCenterX - bubble.x - 6
          y: bubble.height - bubble.b
          Rectangle { x: 3; width: 6; height: bubble.b; color: bubble.fill }
          Rectangle { y: bubble.b; width: 3; height: 3; color: bubble.ink }
          Rectangle { x: 3; y: bubble.b; width: 6; height: 3; color: bubble.fill }
          Rectangle { x: 9; y: bubble.b; width: 3; height: 3; color: bubble.ink }
          Rectangle { x: 3; y: bubble.b + 3; width: 6; height: 3; color: bubble.ink }
        }
        // A frame of lighter wood on the sign.
        Rectangle {
          visible: bubble.sign
          x: bubble.b + 2; y: bubble.b + 2
          width: parent.width - 2 * bubble.b - 4; height: parent.height - 2 * bubble.b - 4
          color: "transparent"
          border.color: "#7A5233"
          border.width: 1
        }
        Column {
          id: bubbleCol
          anchors.centerIn: parent
          width: parent.width - 20
          spacing: 3
          Text {
            id: bubbleLabel
            width: parent.width
            textFormat: Text.PlainText
            text: claude.label
            color: bubble.textColor
            font.family: Style.font.family
            font.bold: true
            font.pixelSize: Style.font.bodySmall
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
          }
          // While it waits for a permission: the command or file it asks for.
          Rectangle {
            id: bubbleAskBox
            visible: claude.waitingDetail !== "" && !bubble.sign
            width: parent.width
            height: visible ? bubbleAsk.implicitHeight + 8 : 0
            color: "#1E1B19"
            Text {
              id: bubbleAsk
              anchors.centerIn: parent
              width: parent.width - 12
              textFormat: Text.PlainText
              text: claude.waitingDetail
              color: "#F2D58E"
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              horizontalAlignment: window.asking ? Text.AlignLeft : Text.AlignHCenter
              wrapMode: window.asking ? Text.WrapAnywhere : Text.NoWrap
              elide: window.asking ? Text.ElideNone : Text.ElideMiddle
            }
          }
          // Your answer. The terminal asks too: the first one counts.
          Item {
            width: parent.width
            height: window.asking ? 34 : 0
            visible: window.asking
            Row {
              id: askRow
              anchors.centerIn: parent
              spacing: 8
              opacity: claude.askReady ? 1 : 0.5
              Repeater {
                model: [{ allow: true, label: "answer.allow" }, { allow: false, label: "answer.deny" }]
                Rectangle {
                  id: askButton
                  required property var modelData
                  width: askLabel.implicitWidth + 24
                  height: 28
                  color: modelData.allow ? (askMouse.containsMouse ? "#3A3531" : "#1A1A1A") : (askMouse.containsMouse ? "#E6DFD3" : "#FFFDF8")
                  border.width: 2
                  border.color: "#1A1A1A"
                  Text {
                    id: askLabel
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: strings.t(askButton.modelData.label)
                    color: askButton.modelData.allow ? "#FFFDF8" : "#1A1A1A"
                    font.family: Style.font.family
                    font.bold: true
                    font.pixelSize: Style.font.caption
                  }
                  MouseArea {
                    id: askMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: claude.reply(askButton.modelData.allow)
                  }
                }
              }
            }
          }
          Text {
            id: bubbleSub
            visible: text !== ""
            width: parent.width
            textFormat: Text.PlainText
            text: claude.subLines.join("\n")
            color: bubble.sign ? "#FFE8C2" : "#6E655D"
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            lineHeight: 1.1
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
          }
        }
      }

      // Where the bubble takes clicks: nowhere, unless it has buttons.
      Item {
        id: askArea
        x: bubble.x
        y: bubble.y
        width: window.asking && bubble.visible ? bubble.width : 0
        height: window.asking && bubble.visible ? bubble.height : 0
      }

      // ---------- Classic caption, under the buddy (over it in a top corner) ----------
      Rectangle {
        id: caption
        visible: !window.bubbleStyle && window.captionShown && !window.covered
        x: window.mainCenterX - width / 2
        y: window.atTop ? 0 : window.baseY + Style.space(6)
        width: Math.min(window.slotW, Math.max(captionText.implicitWidth, projectText.visible ? projectText.implicitWidth : 0) + Style.space(20))
        height: captionCol.implicitHeight + Style.space(8)
        radius: Style.cornerRadius > 0 ? height / 2 : 0
        color: Commons.Util.alpha(Commons.Color.background, 0.8)
        border.width: 1
        border.color: Commons.Util.alpha(Commons.Color.foreground, 0.15)

        Column {
          id: captionCol
          anchors.centerIn: parent
          width: parent.width - Style.space(16)

          Text {
            id: captionText
            width: parent.width
            textFormat: Text.PlainText
            text: claude.label
            color: Commons.Color.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
          }
          Text {
            id: projectText
            visible: text !== ""
            width: parent.width
            textFormat: Text.PlainText
            text: claude.subLines.join(" · ")
            color: Commons.Util.alpha(Commons.Color.foreground, 0.65)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideMiddle
          }
        }
      }
    }
  }
}
