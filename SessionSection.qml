import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"
import "kit"

// The current Claude Code session: context, time, lines and cost.
Column {
  id: part
  required property var plugin
  readonly property var strings: part.plugin.translations
  width: parent.width
  spacing: Style.space(8)

  PanelSectionHeader { text: part.strings.t("session"); foreground: part.plugin.fg; fontFamily: part.plugin.fontFamily }

  PlainLabel {
    plugin: part.plugin
    visible: !part.plugin.live
    text: part.strings.t("noSession")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
    width: parent.width
  }

  Column {
    visible: !!part.plugin.live
    width: parent.width
    spacing: Style.space(6)

    Row {
      width: parent.width
      spacing: Style.space(6)
      Rectangle {
        width: Style.space(7); height: width; radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        color: part.plugin.liveActive ? part.plugin.coral : Commons.Util.alpha(part.plugin.fg, 0.3)
      }
      PlainLabel {
        plugin: part.plugin
        text: part.plugin.live ? String(part.plugin.live.sessionName || part.plugin.live.project || "").slice(0, 80) : ""
        font.pixelSize: Style.font.body
        font.bold: true
        width: parent.width - Style.space(13)
      }
    }
    PlainLabel {
      plugin: part.plugin
      text: part.plugin.live ? [part.plugin.live.model, part.plugin.live.project, part.plugin.live.version ? "v" + part.plugin.live.version : ""]
        .filter(function(x) { return x }).map(function(x) { return String(x).slice(0, 40) }).join(" · ") : ""
      color: part.plugin.dim
      font.pixelSize: Style.font.caption
      width: parent.width
    }

    KV {
      plugin: part.plugin
      key: part.strings.t("context")
      value: part.plugin.live && typeof part.plugin.live.contextPercent === "number"
        ? part.strings.t("contextOf").arg(Commons.I18n.formatNumber(Math.round(part.plugin.live.contextPercent))).arg(part.plugin.fmtTokens(part.plugin.live.contextSize)) : "?"
    }
    Meter { plugin: part.plugin; value: part.plugin.live && typeof part.plugin.live.contextPercent === "number" ? part.plugin.live.contextPercent : 0 }
    KV {
      plugin: part.plugin
      key: part.strings.t("duration")
      value: part.plugin.live && part.plugin.live.durationMs
        ? part.strings.t("durationValue").arg(part.plugin.fmtDuration(part.plugin.live.durationMs / 1000)).arg(part.plugin.fmtDuration((part.plugin.live.apiDurationMs || 0) / 1000)) : "?"
    }
    KV {
      plugin: part.plugin
      key: part.strings.t("lines")
      value: part.plugin.live ? "+" + Commons.I18n.formatNumber(part.plugin.live.linesAdded || 0) + " / −" + Commons.I18n.formatNumber(part.plugin.live.linesRemoved || 0) : ""
    }
    KV {
      plugin: part.plugin
      key: part.strings.t("cost")
      value: part.plugin.live && typeof part.plugin.live.costUsd === "number" ? "$" + Commons.I18n.formatNumber(part.plugin.live.costUsd, 2) : "?"
      hint: part.strings.t("costHint")
    }
  }
}
