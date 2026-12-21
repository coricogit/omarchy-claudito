import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// Seasonal clothes.
Column {
  id: part
  required property var plugin
  readonly property var buddySettings: part.plugin.buddyStore
  readonly property var strings: part.plugin.translations
  width: parent.width
  spacing: Style.space(8)

  PanelSectionHeader { text: part.strings.t("season"); foreground: part.plugin.fg; fontFamily: part.plugin.fontFamily }

  Grid {
    id: seasonRow
    width: parent.width
    columns: 2
    spacing: Style.spacing.xs
    readonly property real cellWidth: (width - spacing * (columns - 1)) / columns
    Repeater {
      model: part.plugin ? part.buddySettings.seasons : []
      OptionPill {
        plugin: part.plugin
        required property string modelData
        required property int index
        section: "season"
        optionIndex: index
        width: seasonRow.cellWidth
        text: part.plugin.seasonLabel(modelData)
        active: part.buddySettings.season === modelData
        onClicked: part.buddySettings.set("season", modelData)
      }
    }
  }

  SettingToggle { plugin: part.plugin; name: "wearHat"; label: part.strings.t("season.hat"); description: part.strings.t("season.hatHint") }
  SettingToggle { plugin: part.plugin; name: "wearOutfit"; label: part.strings.t("season.outfit"); description: part.strings.t("season.outfitHint") }
  SettingToggle { plugin: part.plugin; name: "wearFestive"; label: part.strings.t("season.festive"); description: part.strings.t("season.festiveHint") }
}
