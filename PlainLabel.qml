import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// Plain text in the panel's font and color.
Text {
  id: self
  property var plugin: null
  textFormat: Text.PlainText
  color: self.plugin.fg
  font.family: self.plugin.fontFamily
  elide: Text.ElideRight
}
