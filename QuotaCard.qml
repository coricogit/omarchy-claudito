import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// One plan limit as a card: a ring with the percent, its name, when it
// resets and one line on how it's going (the forecast for the 5-hour window,
// the pace for the week, with a tick where an even pace would be).
Rectangle {
  id: card
  property var plugin: null
  property string label
  property real value: -1
  property var lim
  property var forecast: null
  property var pace: null
  readonly property bool ahead: !!pace && value >= 25 && pace.ahead >= 10
  readonly property bool alarm: value >= 80 || ahead || (!!forecast && forecast.beforeReset === true)
  readonly property color ringColor: alarm ? Commons.Color.urgent : card.plugin.coral

  implicitHeight: cardColumn.implicitHeight + Style.space(24)
  color: Commons.Util.alpha(card.plugin.fg, 0.04)
  border.width: 1
  border.color: alarm ? Commons.Util.alpha(Commons.Color.urgent, 0.6) : Commons.Util.alpha(card.plugin.fg, 0.14)
  radius: Style.cornerRadius

  Column {
    id: cardColumn
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Style.space(12)
    spacing: Style.space(4)

    Item {
      width: parent.width
      height: Style.space(76)

      Canvas {
        id: ring
        width: Style.space(76)
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        renderStrategy: Canvas.Cooperative
        readonly property real fraction: Math.max(0, Math.min(1, card.value / 100))
        readonly property real tick: card.pace ? Math.max(0, Math.min(1, card.pace.expected / 100)) : -1
        readonly property color track: Commons.Util.alpha(card.plugin.fg, 0.14)
        readonly property color tickColor: card.ahead ? Commons.Color.urgent : card.plugin.fg
        onFractionChanged: requestPaint()
        onTickChanged: requestPaint()
        onTrackChanged: requestPaint()
        onTickColorChanged: requestPaint()
        Connections { target: card; function onRingColorChanged() { ring.requestPaint() } }
        onPaint: {
          var ctx = getContext("2d")
          ctx.reset()
          var s = Math.min(width, height), lw = Math.max(5, s * 0.1), r = s / 2 - lw / 2 - 1
          var cx = width / 2, cy = height / 2, top = -Math.PI / 2
          ctx.lineWidth = lw
          ctx.strokeStyle = track
          ctx.beginPath(); ctx.arc(cx, cy, r, 0, Math.PI * 2); ctx.stroke()
          if (card.value >= 0 && fraction > 0) {
            ctx.strokeStyle = card.ringColor
            ctx.beginPath(); ctx.arc(cx, cy, r, top, top + Math.PI * 2 * Math.max(0.01, fraction)); ctx.stroke()
          }
          if (tick >= 0) {   // where an even pace would be by now
            var a = top + Math.PI * 2 * tick
            ctx.lineWidth = Math.max(2, s * 0.03)
            ctx.strokeStyle = tickColor
            ctx.beginPath()
            ctx.moveTo(cx + Math.cos(a) * (r - lw * 0.9), cy + Math.sin(a) * (r - lw * 0.9))
            ctx.lineTo(cx + Math.cos(a) * (r + lw * 0.9), cy + Math.sin(a) * (r + lw * 0.9))
            ctx.stroke()
          }
        }
      }

      PlainLabel {
        plugin: card.plugin
        anchors.centerIn: ring
        text: card.plugin.pctText(card.value)
        font.pixelSize: Style.font.subtitle
        font.bold: true
        color: card.alarm ? Commons.Color.urgent : card.plugin.fg
      }
    }

    PlainLabel {
      plugin: card.plugin
      text: card.label
      font.pixelSize: Style.font.body
      font.bold: true
      horizontalAlignment: Text.AlignHCenter
      width: parent.width
    }
    PlainLabel {
      plugin: card.plugin
      text: card.plugin.resetText(card.lim)
      color: card.plugin.dim
      font.pixelSize: Style.font.caption
      horizontalAlignment: Text.AlignHCenter
      width: parent.width
    }
    PlainLabel {
      plugin: card.plugin
      visible: text !== ""
      text: card.forecast ? card.plugin.forecastShort(card.forecast) : card.pace ? card.plugin.paceShort(card.pace) : ""
      color: card.alarm ? Commons.Color.urgent : card.plugin.dim
      font.pixelSize: Style.font.caption
      font.bold: card.alarm
      horizontalAlignment: Text.AlignHCenter
      wrapMode: Text.WordWrap
      elide: Text.ElideNone
      width: parent.width

      MouseArea { id: lineMouse; anchors.fill: parent; hoverEnabled: true }
      PanelToolTip {
        visible: lineMouse.containsMouse
        text: card.forecast ? card.plugin.forecastText(card.forecast) : card.plugin.paceText(card.pace)
        fontFamily: card.plugin.fontFamily
      }
    }
  }
}
