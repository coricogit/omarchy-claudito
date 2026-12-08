.pragma library

// Text for a notification body, shown as it is. The shell decodes entities
// there and then draws some tags, so escaping does not help: a zero-width
// space keeps either from forming.
function plain(text) {
  var s = String(text || "").replace(/[&<]/g, "$&\u200B").replace(/(https?):\/\//gi, "$1\u200B://")
  if (s.charAt(0) === "-") s = "\u200B" + s
  return s
}
