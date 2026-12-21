import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// The plan limits, first thing in the panel: a card for each, side by side.
Column {
  id: part
  required property var plugin
  readonly property var strings: part.plugin.translations
  width: parent.width
  spacing: Style.space(10)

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

  Row {
    id: cards
    visible: !!part.plugin.five || !!part.plugin.week
    width: parent.width
    spacing: Style.space(10)
    readonly property int shown: (part.plugin.five ? 1 : 0) + (part.plugin.week ? 1 : 0)
    readonly property real cardWidth: shown > 1 ? (width - spacing) / 2 : width

    QuotaCard {
      id: fiveCard
      plugin: part.plugin
      visible: !!part.plugin.five
      width: cards.cardWidth
      height: Math.max(implicitHeight, weekCard.visible ? weekCard.implicitHeight : 0)
      label: part.strings.t("fiveHour")
      value: part.plugin.fivePct
      lim: part.plugin.five
      forecast: part.plugin.fiveForecast
    }
    QuotaCard {
      id: weekCard
      plugin: part.plugin
      visible: !!part.plugin.week
      width: cards.cardWidth
      height: Math.max(implicitHeight, fiveCard.visible ? fiveCard.implicitHeight : 0)
      label: part.strings.t("week")
      value: part.plugin.weekPct
      lim: part.plugin.week
      pace: part.plugin.weekPace
    }
  }

  PlainLabel {
    plugin: part.plugin
    visible: (!!part.plugin.five || !!part.plugin.week) && !!part.plugin.limitsAt && !part.plugin.limitsFresh
    text: part.strings.t("staleLimits").arg(part.plugin.limitsAt ? part.plugin.fmtDuration(part.plugin.now - part.plugin.limitsAt) : "")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }

  PlainLabel {
    plugin: part.plugin
    visible: !!part.plugin.limitsProblem
    text: part.plugin.limitsProblem
      ? part.strings.t("limitsProblem")
          .arg(part.plugin.fmtDuration(part.plugin.now - part.plugin.limitsProblem.since))
          .arg(part.strings.t("problem." + part.plugin.limitsProblem.kind))
      : ""
    color: Commons.Color.warning
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
    width: parent.width
  }
}
