import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"
import "kit"

// The plan limits.
Column {
  id: part
  required property var plugin
  readonly property var strings: part.plugin.translations
  width: parent.width
  spacing: Style.space(10)

  PanelSectionHeader { text: part.strings.t("limits"); foreground: part.plugin.fg; fontFamily: part.plugin.fontFamily }

  PlainLabel {
    plugin: part.plugin
    visible: !part.plugin.five && !part.plugin.week
    text: part.strings.t("noLimits")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
    width: parent.width
  }

  LimitRow { plugin: part.plugin; visible: !!part.plugin.five; label: part.strings.t("fiveHour"); value: part.plugin.fivePct; lim: part.plugin.five; forecast: part.plugin.fiveForecast }
  LimitRow { plugin: part.plugin; visible: !!part.plugin.week; label: part.strings.t("week"); value: part.plugin.weekPct; lim: part.plugin.week; pace: part.plugin.weekPace }

  PlainLabel {
    plugin: part.plugin
    visible: (!!part.plugin.five || !!part.plugin.week) && !!part.plugin.live && !part.plugin.liveActive
    text: part.strings.t("staleLimits").arg(part.plugin.live && part.plugin.live.updated ? part.plugin.fmtDuration(part.plugin.now - part.plugin.live.updated) : "")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }
}
