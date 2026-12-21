import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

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

    Item {
      width: parent.width
      implicitHeight: Math.max(sessionTitleRow.implicitHeight, focusBtn.visible ? focusBtn.implicitHeight : 0)

      Row {
        id: sessionTitleRow
        anchors.left: parent.left
        anchors.right: focusBtn.visible ? focusBtn.left : parent.right
        anchors.rightMargin: focusBtn.visible ? Style.space(6) : 0
        anchors.verticalCenter: parent.verticalCenter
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

      Button {
        id: focusBtn
        visible: part.plugin.canFocusSession
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: "󰖲 " + part.strings.t("session.focus")
        fontSize: Style.font.caption
        foreground: part.plugin.fg
        accent: Commons.Color.accent
        fontFamily: part.plugin.fontFamily
        bordered: true
        hasCursor: part.plugin.cursorActive && part.plugin.focusSection === "focusSession"
        horizontalPadding: Style.space(7)
        verticalPadding: Style.space(2)
        onClicked: { part.plugin.focusActiveSession(); part.plugin.close() }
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

    Meter { plugin: part.plugin; value: part.plugin.live && typeof part.plugin.live.contextPercent === "number" ? part.plugin.live.contextPercent : 0 }

    // Context, time and cost as three numbers; the details in their tooltips.
    Row {
      id: sessionStats
      width: parent.width
      spacing: Style.space(8)
      readonly property real cellWidth: (width - spacing * 2) / 3
      readonly property var live: part.plugin.live

      Repeater {
        model: [
          { value: sessionStats.live && typeof sessionStats.live.contextPercent === "number"
              ? Commons.I18n.formatNumber(Math.round(sessionStats.live.contextPercent)) + " %" : "?",
            label: part.strings.t("session.context").arg(sessionStats.live ? part.plugin.fmtTokens(sessionStats.live.contextSize) : "?"),
            hint: "" },
          { value: sessionStats.live && sessionStats.live.durationMs ? part.plugin.fmtDuration(sessionStats.live.durationMs / 1000) : "?",
            label: sessionStats.live ? "+" + Commons.I18n.formatNumber(sessionStats.live.linesAdded || 0) + " / −" + Commons.I18n.formatNumber(sessionStats.live.linesRemoved || 0) : "",
            hint: sessionStats.live && sessionStats.live.durationMs
              ? part.strings.t("session.timeHint").arg(part.plugin.fmtDuration((sessionStats.live.apiDurationMs || 0) / 1000)) : "" },
          { value: sessionStats.live && typeof sessionStats.live.costUsd === "number" ? "$" + Commons.I18n.formatNumber(sessionStats.live.costUsd, 2) : "?",
            label: part.strings.t("session.cost"),
            hint: part.strings.t("costHint") }
        ]

        Item {
          id: statCell
          required property var modelData
          width: sessionStats.cellWidth
          implicitHeight: statValue.implicitHeight

          Stat {
            id: statValue
            plugin: part.plugin
            width: parent.width
            value: statCell.modelData.value
            label: statCell.modelData.label
          }
          MouseArea { id: statMouse; anchors.fill: parent; hoverEnabled: statCell.modelData.hint !== "" }
          PanelToolTip { visible: statMouse.containsMouse && statCell.modelData.hint !== ""; text: statCell.modelData.hint; fontFamily: part.plugin.fontFamily }
        }
      }
    }
  }
}
