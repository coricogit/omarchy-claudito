import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"
import "kit"

// A big number with its label, in the Usage grid.
Column {
  id: stat
  property var plugin: null
  property string label
  property string value
  width: parent ? parent.cellWidth : 0
  spacing: 0
  PlainLabel { plugin: stat.plugin; text: stat.value; font.pixelSize: Style.font.subtitle; font.bold: true; width: parent.width }
  PlainLabel { plugin: stat.plugin; text: stat.label; color: stat.plugin.dim; font.pixelSize: Style.font.caption; width: parent.width }
}
