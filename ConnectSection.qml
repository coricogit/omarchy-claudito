import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"
import "kit"

// Shown until Claude Code reports to Claudito: how to connect it.
Column {
  id: part
  required property var plugin
  readonly property var strings: part.plugin.translations
  visible: !part.plugin.connected
  width: parent.width
  spacing: Style.space(8)

  PlainLabel {
    plugin: part.plugin
    text: part.strings.t("connect.text")
    font.pixelSize: Style.font.bodySmall
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
    width: parent.width
  }
  Button {
    text: part.strings.t("connect.button")
    fontSize: Style.font.caption
    foreground: part.plugin.fg
    fontFamily: part.plugin.fontFamily
    bordered: true
    hasCursor: part.plugin.cursorActive && part.plugin.focusSection === "connect"
    onClicked: part.plugin.connectClaude()
    onHovered: function(isHovered) { if (isHovered) part.plugin.hoverCursor("connect", -1) }
  }
  PlainLabel {
    plugin: part.plugin
    visible: part.plugin.connectError !== ""
    text: part.plugin.connectError
    color: Commons.Color.urgent
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
    width: parent.width
  }
}
