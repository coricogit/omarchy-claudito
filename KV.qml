import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"
import "kit"

// A key on the left and its value on the right, with an optional tooltip.
Item {
  id: kv
  property var plugin: null
  property string key
  property string value
  property string hint: ""
  width: parent ? parent.width : 0
  implicitHeight: kvKey.implicitHeight
  PlainLabel { plugin: kv.plugin; id: kvKey; text: kv.key; color: kv.plugin.dim; font.pixelSize: Style.font.bodySmall; anchors.left: parent.left }
  PlainLabel {
    plugin: kv.plugin
    id: kvValue
    text: kv.value
    font.pixelSize: Style.font.bodySmall
    font.bold: true
    anchors.right: parent.right
    MouseArea { id: kvMouse; anchors.fill: parent; hoverEnabled: kv.hint !== "" }
    PanelToolTip { visible: kvMouse.containsMouse && kv.hint !== ""; text: kv.hint; fontFamily: kv.plugin.fontFamily }
  }
}
