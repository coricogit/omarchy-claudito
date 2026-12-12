import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// Usage: today's timeline, tokens by period, projects and models.
Column {
  id: part
  required property var plugin
  readonly property var strings: part.plugin.translations
  width: parent.width
  spacing: Style.space(10)

  PanelSectionHeader { text: part.strings.t("usage"); foreground: part.plugin.fg; fontFamily: part.plugin.fontFamily }

  // Today's timeline: a stretch per hat, from the first one to now.
  PlainLabel {
    plugin: part.plugin
    text: part.plugin.today && part.plugin.today.seconds > 0
      ? part.strings.t("day.title").arg(part.plugin.fmtDuration(part.plugin.today.seconds)) : part.strings.t("day.none")
    color: part.plugin.today && part.plugin.today.seconds > 0 ? part.plugin.fg : part.plugin.dim
    font.pixelSize: Style.font.bodySmall
    font.bold: !!part.plugin.today && part.plugin.today.seconds > 0
    width: parent.width
  }

  Item {
    id: dayStrip
    visible: !!part.plugin.today && part.plugin.today.spans.length > 0
    readonly property var spans: part.plugin.today ? part.plugin.today.spans : []
    readonly property real from: spans.length ? Math.floor(spans[0].start / 3600) * 3600 : 0
    readonly property real to: spans.length
      ? Math.max(part.plugin.now, spans[spans.length - 1].end, from + 3600) : 1
    width: parent.width
    height: Style.space(18)

    Rectangle {
      anchors.fill: parent
      color: Commons.Util.alpha(part.plugin.fg, 0.08)
      radius: Math.min(2, Style.cornerRadius)
    }
    Repeater {
      model: part.plugin ? dayStrip.spans : []
      Rectangle {
        required property var modelData
        x: dayStrip.width * (modelData.start - dayStrip.from) / (dayStrip.to - dayStrip.from)
        width: Math.max(2, dayStrip.width * (modelData.end - modelData.start) / (dayStrip.to - dayStrip.from))
        height: dayStrip.height
        color: part.plugin.modeColors[modelData.mode] || part.plugin.dim
        MouseArea { id: spanMouse; anchors.fill: parent; hoverEnabled: true }
        PanelToolTip {
          visible: spanMouse.containsMouse
          fontFamily: part.plugin.fontFamily
          text: part.strings.t("day.mode." + modelData.mode)
            + (modelData.project ? " · " + modelData.project : "")
            + "\n" + part.plugin.clockText(modelData.start) + "–" + part.plugin.clockText(modelData.end)
            + " (" + part.plugin.fmtDuration(modelData.end - modelData.start) + ")"
        }
      }
    }
  }

  Item {
    visible: dayStrip.visible
    width: parent.width
    implicitHeight: dayFrom.implicitHeight
    PlainLabel { plugin: part.plugin; id: dayFrom; text: part.plugin.clockText(dayStrip.from); color: part.plugin.dim; font.pixelSize: Style.font.caption; anchors.left: parent.left }
    PlainLabel { plugin: part.plugin; text: part.plugin.clockText(dayStrip.to); color: part.plugin.dim; font.pixelSize: Style.font.caption; anchors.right: parent.right }
  }

  Grid {
    id: dayLegend
    visible: part.plugin.todayModes.length > 0
    width: parent.width
    columns: 2
    rowSpacing: Style.space(4)
    columnSpacing: Style.space(8)
    Repeater {
      model: part.plugin ? part.plugin.todayModes.slice(0, 6) : []
      Row {
        required property var modelData
        width: (dayLegend.width - dayLegend.columnSpacing) / 2
        spacing: Style.space(6)
        Rectangle {
          width: Style.space(8)
          height: width
          anchors.verticalCenter: parent.verticalCenter
          color: part.plugin.modeColors[modelData.mode]
        }
        PlainLabel {
          plugin: part.plugin
          text: part.strings.t("day.mode." + modelData.mode) + " " + part.plugin.fmtDuration(modelData.seconds)
          font.pixelSize: Style.font.caption
          width: parent.width - Style.space(14)
        }
      }
    }
  }

  Grid {
    id: periodRow
    width: parent.width
    columns: 3
    spacing: Style.spacing.xs
    readonly property real cellWidth: (width - spacing * (columns - 1)) / columns
    Repeater {
      model: part.plugin ? [part.strings.t("today"), part.strings.t("days7"), part.strings.t("days30")] : []
      OptionPill {
        plugin: part.plugin
        required property string modelData
        required property int index
        section: "period"
        optionIndex: index
        width: periodRow.cellWidth
        text: modelData
        active: part.plugin.period === index
        onClicked: part.plugin.period = index
      }
    }
  }

  Grid {
    id: statGrid
    width: parent.width
    columns: 3
    rowSpacing: Style.space(8)
    columnSpacing: Style.space(8)
    readonly property real cellWidth: (width - columnSpacing * (columns - 1)) / columns
    Stat { plugin: part.plugin; label: part.strings.t("output"); value: part.plugin.periodData ? part.plugin.fmtTokens(part.plugin.periodData.out) : "–" }
    Stat { plugin: part.plugin; label: part.strings.t("input"); value: part.plugin.periodData ? part.plugin.fmtTokens(part.plugin.periodData.in + part.plugin.periodData.cacheW) : "–" }
    Stat { plugin: part.plugin; label: part.strings.t("cacheRead"); value: part.plugin.periodData ? part.plugin.fmtTokens(part.plugin.periodData.cacheR) : "–" }
    Stat { plugin: part.plugin; label: part.strings.t("messages"); value: part.plugin.periodData ? Commons.I18n.formatNumber(part.plugin.periodData.msgs) : "–" }
    Stat { plugin: part.plugin; label: part.strings.t("sessions"); value: part.plugin.periodData ? Commons.I18n.formatNumber(part.plugin.periodData.sessions || 0) : "–" }
  }

  // Days before the first transcript have no data rather than no use: the
  // chart starts at that day, says it is still gathering until it has 14,
  // and waits for 3 before drawing anything.
  readonly property int chartSpan: 14
  readonly property var chartDays: {
    var all = part.plugin.usage && Array.isArray(part.plugin.usage.daily) ? part.plugin.usage.daily.slice(-chartSpan) : []
    var since = part.plugin.usage ? String(part.plugin.usage.dataSince || "") : ""
    return since ? all.filter(function(d) { return String(d.day) >= since }) : all
  }

  PlainLabel {
    plugin: part.plugin
    text: part.chartDays.length >= part.chartSpan ? part.strings.t("perDay")
      : part.strings.t("perDay.gathering").arg(Commons.I18n.formatNumber(part.chartDays.length)).arg(Commons.I18n.formatNumber(part.chartSpan))
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }

  PlainLabel {
    plugin: part.plugin
    visible: part.chartDays.length < 3
    text: part.strings.t("perDay.soon")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
    width: parent.width
  }

  Item {
    id: chart
    visible: part.chartDays.length >= 3
    readonly property var days: part.chartDays
    readonly property real maxOut: Math.max.apply(null, [1].concat(days.map(function(d) { return d.out || 0 })))
    width: parent.width
    height: Style.space(56)

    Row {
      anchors.fill: parent
      spacing: Style.space(2)
      Repeater {
        model: part.plugin ? chart.days : []
        Item {
          required property var modelData
          required property int index
          width: (chart.width - Style.space(2) * (chart.days.length - 1)) / Math.max(1, chart.days.length)
          height: chart.height

          Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: Math.max(2, parent.height * (modelData.out || 0) / chart.maxOut)
            radius: Math.min(2, Style.cornerRadius)
            color: index === chart.days.length - 1 ? part.plugin.coral : Commons.Util.alpha(part.plugin.coral, 0.5)
            opacity: modelData.out > 0 ? 1 : 0.3
          }
          MouseArea { id: barMouse; anchors.fill: parent; hoverEnabled: true }
          PanelToolTip {
            visible: barMouse.containsMouse
            fontFamily: part.plugin.fontFamily
            text: new Date(String(modelData.day) + "T12:00:00").toLocaleDateString(Qt.locale(Commons.I18n.formatLocale), "ddd d MMM")
              + "\n" + part.strings.t("output") + ": " + part.plugin.fmtTokens(modelData.out)
              + "\n" + part.strings.t("messages") + ": " + Commons.I18n.formatNumber(modelData.msgs || 0)
          }
        }
      }
    }
  }

  PlainLabel {
    plugin: part.plugin
    text: part.strings.t("projects")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }
  ShareList { plugin: part.plugin; rows: part.plugin.usage && Array.isArray(part.plugin.usage.projects) ? part.plugin.usage.projects : [] }

  PlainLabel {
    plugin: part.plugin
    text: part.strings.t("models")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }
  ShareList { plugin: part.plugin; rows: part.plugin.usage && Array.isArray(part.plugin.usage.models) ? part.plugin.usage.models : [] }
}
