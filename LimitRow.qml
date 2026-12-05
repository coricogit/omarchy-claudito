import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// One plan limit: its name, percent, meter, reset and forecast.
Column {
  id: limitRow
  property var plugin: null
  property string label
  property real value: -1
  property var lim
  property var forecast: null
  width: parent ? parent.width : 0
  spacing: Style.space(4)

  Item {
    width: parent.width
    implicitHeight: limitName.implicitHeight
    PlainLabel { plugin: limitRow.plugin; id: limitName; text: limitRow.label; font.pixelSize: Style.font.body; anchors.left: parent.left }
    PlainLabel {
      plugin: limitRow.plugin
      text: limitRow.plugin.pctText(limitRow.value)
      font.pixelSize: Style.font.body
      font.bold: true
      color: limitRow.plugin.levelColor(limitRow.value)
      anchors.right: parent.right
    }
  }
  Meter { plugin: limitRow.plugin; value: Math.max(0, limitRow.value) }
  PlainLabel {
    plugin: limitRow.plugin
    text: limitRow.plugin.resetText(limitRow.lim)
    color: limitRow.plugin.dim
    font.pixelSize: Style.font.caption
    width: parent.width
  }
  PlainLabel {
    plugin: limitRow.plugin
    visible: !!limitRow.forecast
    text: limitRow.plugin.forecastText(limitRow.forecast)
    color: limitRow.forecast && limitRow.forecast.beforeReset ? Commons.Color.urgent : limitRow.plugin.dim
    font.pixelSize: Style.font.caption
    font.bold: !!limitRow.forecast && limitRow.forecast.beforeReset
    width: parent.width
    wrapMode: Text.WordWrap
    elide: Text.ElideNone
  }
}
