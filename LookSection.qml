import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// The buddy's look: colour and caption.
Column {
  id: part
  required property var plugin
  readonly property var buddySettings: part.plugin.buddyStore
  readonly property var strings: part.plugin.translations
  width: parent.width
  spacing: Style.space(8)

  PanelSectionHeader { text: part.strings.t("look"); foreground: part.plugin.fg; fontFamily: part.plugin.fontFamily }

  PlainLabel {
    plugin: part.plugin
    text: part.strings.t("barStyle")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }
  Grid {
    id: barStyleRow
    width: parent.width
    columns: 2
    spacing: Style.spacing.xs
    readonly property real cellWidth: (width - spacing * (columns - 1)) / columns
    Repeater {
      model: part.plugin ? part.buddySettings.barStyles : []
      OptionPill {
        plugin: part.plugin
        required property string modelData
        required property int index
        section: "barStyle"
        optionIndex: index
        width: barStyleRow.cellWidth
        text: part.strings.t("barStyle." + modelData)
        active: part.buddySettings.barStyle === modelData
        onClicked: part.buddySettings.set("barStyle", modelData)
      }
    }
  }

  PlainLabel {
    plugin: part.plugin
    text: part.strings.t("skin")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }
  Grid {
    id: skinRow
    width: parent.width
    columns: 3
    spacing: Style.spacing.xs
    readonly property real cellWidth: (width - spacing * (columns - 1)) / columns
    Repeater {
      model: part.plugin ? part.buddySettings.skins : []
      OptionPill {
        plugin: part.plugin
        required property string modelData
        required property int index
        section: "skin"
        optionIndex: index
        width: skinRow.cellWidth
        text: part.strings.t("skin." + modelData)
        active: part.buddySettings.skin === modelData
        onClicked: part.buddySettings.set("skin", modelData)
      }
    }
  }

  PlainLabel {
    plugin: part.plugin
    text: part.strings.t("caption")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }
  Grid {
    id: captionRow
    width: parent.width
    columns: 2
    spacing: Style.spacing.xs
    enabled: part.buddySettings.buddy
    opacity: enabled ? 1 : 0.5
    readonly property real cellWidth: (width - spacing * (columns - 1)) / columns
    Repeater {
      model: part.plugin ? part.buddySettings.captions : []
      OptionPill {
        plugin: part.plugin
        required property string modelData
        required property int index
        section: "caption"
        optionIndex: index
        width: captionRow.cellWidth
        text: part.strings.t("caption." + modelData)
        active: part.buddySettings.caption === modelData
        onClicked: part.buddySettings.set("caption", modelData)
      }
    }
  }

  SettingToggle {
    plugin: part.plugin
    name: "captionAuto"
    enabled: part.buddySettings.buddy
    opacity: enabled ? 1 : 0.5
    label: part.strings.t("captionAuto")
    description: part.strings.t("captionAutoHint")
  }

  PlainLabel {
    plugin: part.plugin
    text: part.strings.t("buddy.click")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
  }
}
