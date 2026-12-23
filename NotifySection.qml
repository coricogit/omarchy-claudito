import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// Notifications.
Column {
  id: part
  required property var plugin
  readonly property var strings: part.plugin.translations
  width: parent.width
  spacing: Style.space(8)

  PanelSectionHeader { text: part.strings.t("notify"); foreground: part.plugin.fg; fontFamily: part.plugin.fontFamily }

  SettingToggle { plugin: part.plugin; name: "notifyWaiting"; label: part.strings.t("notify.onWaiting"); description: part.strings.t("notify.onWaitingHint") }
  SettingToggle {
    plugin: part.plugin
    name: "answer"
    label: part.strings.t("answer")
    description: part.strings.t("answerHint")
    onClicked: part.plugin.setAnswer(!checked)
  }
  SettingToggle { plugin: part.plugin; name: "notifyDone"; label: part.strings.t("notify.onDone"); description: part.strings.t("notify.onDoneHint") }
  SettingToggle { plugin: part.plugin; name: "notifyLimit"; label: part.strings.t("notify.onLimit"); description: part.strings.t("notify.onLimitHint") }
  SettingToggle { plugin: part.plugin; name: "sounds"; label: part.strings.t("sounds"); description: part.strings.t("soundsHint") }
  SettingToggle { plugin: part.plugin; name: "respectQuiet"; label: part.strings.t("respectQuiet"); description: part.strings.t("respectQuietHint") }
  SettingToggle { plugin: part.plugin; name: "hideInGames"; label: part.strings.t("hideInGames"); description: part.strings.t("hideInGamesHint") }
  SettingToggle { plugin: part.plugin; name: "fetchLimits"; label: part.strings.t("fetchLimits"); description: part.strings.t("fetchLimitsHint") }
}
