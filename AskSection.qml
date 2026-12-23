import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// The permission Claude Code is waiting for, whole, with your answer. The
// terminal asks too: the first answer counts.
Column {
  id: part
  required property var plugin
  required property var claude
  readonly property var strings: part.plugin.translations
  visible: part.claude.asking
  width: parent.width
  spacing: Style.space(8)

  PanelSectionHeader {
    text: part.claude.label + (part.claude.project ? " · " + part.claude.project : "")
    foreground: part.plugin.fg
    fontFamily: part.plugin.fontFamily
  }

  Rectangle {
    width: parent.width
    height: question.implicitHeight + Style.space(16)
    radius: Style.cornerRadius
    color: Commons.Util.alpha(part.plugin.fg, 0.08)
    PlainLabel {
      id: question
      plugin: part.plugin
      anchors.centerIn: parent
      width: parent.width - Style.space(20)
      text: part.claude.ask.text || ""
      font.pixelSize: Style.font.bodySmall
      wrapMode: Text.WrapAnywhere
      elide: Text.ElideNone
    }
  }

  Row {
    spacing: Style.space(8)
    Repeater {
      model: ["answer.allow", "answer.deny"]
      Button {
        required property string modelData
        required property int index
        text: part.strings.t(modelData)
        active: index === 0
        enabled: part.claude.askReady
        bordered: true
        fontSize: Style.font.caption
        foreground: part.plugin.fg
        fontFamily: part.plugin.fontFamily
        hasCursor: part.plugin.cursorActive && part.plugin.focusSection === "ask" && part.plugin.selectedIndex === index
        onClicked: part.claude.reply(index === 0)
        onHovered: function(isHovered) { if (isHovered) part.plugin.hoverCursor("ask", index) }
      }
    }
  }
  PanelSeparator { foreground: part.plugin.fg }
}
