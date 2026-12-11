import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"
import "kit"

// The desktop buddy's settings: on, above windows, corner and size.
Column {
  id: part
  required property var plugin
  readonly property var buddySettings: part.plugin.buddyStore
  readonly property var strings: part.plugin.translations
  width: parent.width
  spacing: Style.space(8)

  PanelSectionHeader { text: part.strings.t("buddy"); foreground: part.plugin.fg; fontFamily: part.plugin.fontFamily }

  Toggle {
    width: parent.width
    label: part.strings.t("buddy.show")
    description: part.strings.t("buddy.showHint")
    checked: part.buddySettings.buddy
    hasCursor: part.plugin.cursorActive && part.plugin.focusSection === "buddy"
    foreground: part.plugin.fg
    fontFamily: part.plugin.fontFamily
    onClicked: part.buddySettings.set("buddy", !part.buddySettings.buddy)
    onHovered: function(isHovered) { if (isHovered) part.plugin.hoverCursor("buddy", -1) }
  }

  Toggle {
    width: parent.width
    enabled: part.buddySettings.buddy
    opacity: enabled ? 1 : 0.5
    label: part.strings.t("buddy.onTop")
    description: part.strings.t("buddy.onTopHint")
    checked: part.buddySettings.onTop
    hasCursor: part.plugin.cursorActive && part.plugin.focusSection === "onTop"
    foreground: part.plugin.fg
    fontFamily: part.plugin.fontFamily
    onClicked: part.buddySettings.set("onTop", !part.buddySettings.onTop)
    onHovered: function(isHovered) { if (isHovered) part.plugin.hoverCursor("onTop", -1) }
  }

  PlainLabel {
    plugin: part.plugin
    visible: Quickshell.screens.length > 1
    text: part.strings.t("buddy.monitor")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }
  Grid {
    id: monitorRow
    visible: Quickshell.screens.length > 1
    width: parent.width
    columns: Math.max(1, Math.min(4, Quickshell.screens.length + 1))
    spacing: Style.spacing.xs
    enabled: part.buddySettings.buddy
    opacity: enabled ? 1 : 0.5
    readonly property real cellWidth: (width - spacing * (columns - 1)) / columns
    Repeater {
      model: part.plugin ? Quickshell.screens.length + 1 : []
      OptionPill {
        plugin: part.plugin
        required property int index
        readonly property string screenName: part.plugin.monitorName(index)
        section: "monitor"
        optionIndex: index
        width: monitorRow.cellWidth
        text: screenName === "*" ? part.strings.t("buddy.allMonitors") : screenName.slice(0, 20)
        active: part.plugin.monitorIndex() === index
        onClicked: part.buddySettings.set("monitor", screenName)
      }
    }
  }

  PlainLabel {
    plugin: part.plugin
    text: part.strings.t("buddy.corner")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }
  Grid {
    id: cornerRow
    width: parent.width
    columns: 4
    spacing: Style.spacing.xs
    enabled: part.buddySettings.buddy
    opacity: enabled ? 1 : 0.5
    readonly property real cellWidth: (width - spacing * (columns - 1)) / columns
    Repeater {
      model: part.plugin ? part.buddySettings.corners : []
      OptionPill {
        plugin: part.plugin
        required property string modelData
        required property int index
        section: "corner"
        optionIndex: index
        width: cornerRow.cellWidth
        text: part.strings.t("corner." + modelData)
        active: part.buddySettings.corner === modelData
        onClicked: part.buddySettings.set("corner", modelData)
      }
    }
  }

  PlainLabel {
    plugin: part.plugin
    text: part.strings.t("buddy.size")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }
  Grid {
    id: sizeRow
    width: parent.width
    columns: 3
    spacing: Style.spacing.xs
    enabled: part.buddySettings.buddy
    opacity: enabled ? 1 : 0.5
    readonly property real cellWidth: (width - spacing * (columns - 1)) / columns
    Repeater {
      model: part.plugin ? part.buddySettings.sizes : []
      OptionPill {
        plugin: part.plugin
        required property string modelData
        required property int index
        section: "size"
        optionIndex: index
        width: sizeRow.cellWidth
        text: part.strings.t("size." + modelData)
        active: part.buddySettings.size === modelData
        onClicked: part.buddySettings.set("size", modelData)
      }
    }
  }
}
