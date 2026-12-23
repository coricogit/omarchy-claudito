import QtQuick
import Quickshell
import Quickshell.Io

// Claudito's settings, shared by the service (which draws the buddy) and
// the bar panel (which changes them). Kept in
// ~/.local/state/claudito/omarchy.json so both see every change.
Item {
  id: root
  visible: false

  readonly property var corners: ["top-left", "top-right", "bottom-left", "bottom-right"]
  readonly property var sizes: ["small", "medium", "large"]
  readonly property var seasons: ["auto", "spring", "summer", "autumn", "winter", "none"]
  readonly property var skins: ["coral", "kanagawa", "mint", "midnight", "accent"]
  readonly property var captions: ["bubble", "classic"]
  readonly property var barStyles: ["compact", "dual", "live", "icon"]

  property bool buddy: true
  property bool onTop: false
  property string corner: "bottom-right"
  property string size: "medium"
  // Screen name (e.g. DP-1); empty means the first screen.
  property string monitor: ""
  // "auto", one of the seasons, or "none".
  property string season: "auto"
  property bool wearHat: true
  property bool wearOutfit: true
  property bool wearFestive: true
  property bool fetchLimits: true
  property bool notifyWaiting: true
  property bool notifyDone: true
  property bool notifyLimit: true
  // Body colour: one of skins ("accent" follows the Omarchy theme).
  property string skin: "coral"
  property string barStyle: "dual"
  // A speech bubble over its head, or the classic caption under it; shown
  // always, or only for a few seconds when something happens.
  property string caption: "bubble"
  property bool captionAuto: false
  // 8-bit sounds when a session waits for you or a task ends.
  property bool sounds: false
  // Keep quiet (no sounds, no notifications) while Do not disturb is on.
  property bool respectQuiet: true
  property bool hideInGames: true
  // Buttons to answer permission requests (claudito-answer); off until asked for.
  property bool answer: false
  property bool loaded: false

  readonly property string dir: Quickshell.env("HOME") + "/.local/state/claudito"
  readonly property string path: dir + "/omarchy.json"

  function apply(text) {
    var s = {}
    try { s = JSON.parse(text || "{}") || {} } catch (e) { s = {} }
    buddy = s.buddy !== false
    onTop = s.onTop === true
    corner = corners.indexOf(s.corner) >= 0 ? s.corner : "bottom-right"
    size = sizes.indexOf(s.size) >= 0 ? s.size : "medium"
    monitor = typeof s.monitor === "string" ? s.monitor.slice(0, 64) : ""
    season = seasons.indexOf(s.season) >= 0 ? s.season : "auto"
    wearHat = s.wearHat !== false
    wearOutfit = s.wearOutfit !== false
    wearFestive = s.wearFestive !== false
    fetchLimits = s.fetchLimits !== false
    notifyWaiting = s.notifyWaiting !== false
    notifyDone = s.notifyDone !== false
    notifyLimit = s.notifyLimit !== false
    skin = skins.indexOf(s.skin) >= 0 ? s.skin : "coral"
    barStyle = barStyles.indexOf(s.barStyle) >= 0 ? s.barStyle : "dual"
    caption = captions.indexOf(s.caption) >= 0 ? s.caption : "bubble"
    captionAuto = s.captionAuto === true
    sounds = s.sounds === true
    respectQuiet = s.respectQuiet !== false
    hideInGames = s.hideInGames !== false
    answer = s.answer === true
    loaded = true
  }

  // The season or special date to dress for ("" for none).
  function seasonFor(current, holiday) {
    if (season === "none") return ""
    if (season !== "auto") return season
    return (wearFestive && holiday) ? holiday : current
  }

  property string _queuedJson: ""

  function _flushWrite(jsonText) {
    writer.command = ["sh", "-c", 'mkdir -p -m 700 "$1" && t="$(mktemp "$3.XXXXXX")" && printf "%s\\n" "$2" > "$t" && mv -f "$t" "$3"',
                      "claudito", dir, jsonText, path]
    writer.running = true
  }

  function set(name, value) {
    var next = { buddy: buddy, onTop: onTop, corner: corner, size: size, monitor: monitor,
                 season: season, wearHat: wearHat, wearOutfit: wearOutfit, wearFestive: wearFestive,
                 fetchLimits: fetchLimits,
                 notifyWaiting: notifyWaiting, notifyDone: notifyDone, notifyLimit: notifyLimit, skin: skin, barStyle: barStyle, caption: caption,
                 captionAuto: captionAuto, sounds: sounds, respectQuiet: respectQuiet,
                 hideInGames: hideInGames, answer: answer }
    next[name] = value
    var payload = JSON.stringify(next)
    apply(payload)
    if (writer.running) _queuedJson = payload
    else _flushWrite(payload)
  }

  Process {
    id: writer
    onExited: {
      if (root._queuedJson !== "") {
        var nextPayload = root._queuedJson
        root._queuedJson = ""
        root._flushWrite(nextPayload)
      }
    }
  }

  // Shared with the other half of the plugin, which may rewrite it at any
  // time. Until the first change is saved there is no file, and the defaults
  // apply.
  LiveFile {
    id: file
    path: root.path
    onUpdated: root.apply(file.text)
  }
}
