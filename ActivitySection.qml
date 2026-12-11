import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"
import "kit"

// Activity: streak, calendar and achievements.
Column {
  id: part
  required property var plugin
  readonly property var strings: part.plugin.translations
  visible: !!part.plugin.act
  width: parent.width
  spacing: Style.space(8)

  PanelSectionHeader { text: part.strings.t("activity"); foreground: part.plugin.fg; fontFamily: part.plugin.fontFamily }

  Item {
    width: parent.width
    height: streakLabel.implicitHeight
    PlainLabel {
      plugin: part.plugin
      id: streakLabel
      anchors.left: parent.left
      anchors.right: bestLabel.left
      anchors.rightMargin: Style.space(8)
      readonly property int streak: part.plugin.act ? Math.max(0, Math.floor(Number(part.plugin.act.streak) || 0)) : 0
      text: streak > 0 ? part.strings.tn("streak", streak).arg(Commons.I18n.formatNumber(streak)) : part.strings.t("streakNone")
      font.bold: streak > 0
      font.pixelSize: Style.font.bodySmall
    }
    PlainLabel {
      plugin: part.plugin
      id: bestLabel
      readonly property int best: part.plugin.act ? Math.max(0, Math.floor(Number(part.plugin.act.best) || 0)) : 0
      visible: best > 0
      anchors.right: parent.right
      text: part.strings.t("bestStreak").arg(Commons.I18n.formatNumber(best))
      color: part.plugin.dim
      font.pixelSize: Style.font.caption
    }
  }

  PlainLabel {
    plugin: part.plugin
    text: part.strings.t("calendar")
    color: part.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }

  Item {
    id: calendar
    readonly property var days: part.plugin.act && Array.isArray(part.plugin.act.calendar) ? part.plugin.act.calendar.slice(-140) : []
    // Rows are weekdays, Monday on top; the first column may start mid-week.
    readonly property int offset: days.length ? (new Date(String(days[0].day) + "T12:00:00").getDay() + 6) % 7 : 0
    readonly property int columns: Math.max(1, Math.ceil((offset + days.length) / 7))
    readonly property real maxOut: Math.max.apply(null, [1].concat(days.map(function(d) { return Number(d.out) || 0 })))
    readonly property int gap: 2
    readonly property int cell: Math.max(4, Math.floor((width - gap * (columns - 1)) / columns))
    width: parent.width
    height: 7 * cell + 6 * gap

    function level(out) {
      out = Number(out) || 0
      if (out <= 0) return 0
      return Math.min(4, 1 + Math.floor(3 * Math.sqrt(out / maxOut)))
    }

    Repeater {
      model: part.plugin ? calendar.days : []
      Rectangle {
        required property var modelData
        required property int index
        readonly property int pos: index + calendar.offset
        readonly property int lvl: calendar.level(modelData.out)
        x: Math.floor(pos / 7) * (calendar.cell + calendar.gap)
        y: pos % 7 * (calendar.cell + calendar.gap)
        width: calendar.cell
        height: calendar.cell
        radius: Math.min(2, Style.cornerRadius)
        color: lvl === 0 ? Commons.Util.alpha(part.plugin.fg, 0.1) : Commons.Util.alpha(part.plugin.coral, [0, 0.3, 0.55, 0.8, 1][lvl])
        border.width: index === calendar.days.length - 1 ? 1 : 0
        border.color: part.plugin.fg
        MouseArea { id: dayMouse; anchors.fill: parent; hoverEnabled: true }
        PanelToolTip {
          visible: dayMouse.containsMouse
          fontFamily: part.plugin.fontFamily
          text: part.strings.t("dayTip")
            .arg(new Date(String(modelData.day) + "T12:00:00").toLocaleDateString(Qt.locale(Commons.I18n.formatLocale), "ddd d MMM"))
            .arg(part.plugin.fmtTokens(Number(modelData.out) || 0))
        }
      }
    }
  }

  Flow {
    width: parent.width
    spacing: Style.space(6)
    Repeater {
      model: part.plugin ? part.plugin.act && Array.isArray(part.plugin.act.achievements) ? part.plugin.act.achievements.slice(0, 10) : [] : []
      Rectangle {
        id: badge
        required property var modelData
        readonly property bool got: modelData.got === true
        readonly property string achId: ["streak7", "million", "sessions100", "nightOwl", "marathon"].indexOf(modelData.id) >= 0 ? modelData.id : ""
        visible: achId !== ""
        width: badgeText.implicitWidth + Style.space(14)
        height: badgeText.implicitHeight + Style.space(8)
        radius: Math.min(4, Style.cornerRadius)
        color: got ? Commons.Util.alpha(part.plugin.coral, 0.22) : "transparent"
        border.width: got ? 0 : 1
        border.color: Commons.Util.alpha(part.plugin.fg, 0.25)
        PlainLabel {
          plugin: part.plugin
          id: badgeText
          anchors.centerIn: parent
          text: (badge.got ? "★ " : "") + part.strings.t("ach." + badge.achId) + (badge.got ? "" : part.plugin.progress(badge.modelData))
          font.pixelSize: Style.font.caption
          font.bold: badge.got
          opacity: badge.got ? 1 : 0.6
        }
        MouseArea { id: badgeMouse; anchors.fill: parent; hoverEnabled: true }
        PanelToolTip {
          visible: badgeMouse.containsMouse && badge.achId === "nightOwl"
          fontFamily: part.plugin.fontFamily
          text: part.strings.t("ach.nightOwlTip")
        }
      }
    }
  }
}
