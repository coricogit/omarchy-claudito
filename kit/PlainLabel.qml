// Copied from corico-kit (f47d3d143d): edit qml/PlainLabel.qml there and run ./sync,
// not this copy.
import QtQuick
import qs.Commons
import qs.Commons as Commons

// Plain text (never rich text) in the panel's font and color.
// `plugin` is the panel: its `fg` and `fontFamily` win, then its bar's, then
// the shell's own, so a label works with or without one.
Text {
  id: self
  property var plugin: null

  readonly property var _bar: self.plugin && self.plugin.bar ? self.plugin.bar : null

  textFormat: Text.PlainText
  color: self.plugin && self.plugin.fg !== undefined ? self.plugin.fg
       : self._bar ? self._bar.foreground : Commons.Color.foreground
  font.family: self.plugin && self.plugin.fontFamily !== undefined ? self.plugin.fontFamily
             : self._bar ? self._bar.fontFamily : Style.font.family
  font.pixelSize: Style.font.body
  elide: Text.ElideRight
}
