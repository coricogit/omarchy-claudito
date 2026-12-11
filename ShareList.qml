import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"
import "kit"

// Rows of a name, its tokens and a meter of its share.
Column {
  id: share
  property var plugin: null
  readonly property var strings: share.plugin.translations
  property var rows: []
  readonly property real total: (rows || []).reduce(function(a, r) { return a + (r.out || 0) }, 0) || 1
  width: parent ? parent.width : 0
  spacing: Style.space(6)

  PlainLabel {
    plugin: share.plugin
    visible: !share.rows || share.rows.length === 0
    text: share.strings.t("noData")
    color: share.plugin.dim
    font.pixelSize: Style.font.caption
  }
  Repeater {
    model: share.rows
    Column {
      required property var modelData
      width: share.width
      spacing: Style.space(2)
      Item {
        width: parent.width
        implicitHeight: shareName.implicitHeight
        PlainLabel {
          plugin: share.plugin
          id: shareName
          text: String(modelData.name || "?").replace(/^claude-/, "").slice(0, 60)
          font.pixelSize: Style.font.bodySmall
          anchors.left: parent.left
          anchors.right: shareValue.left
          anchors.rightMargin: Style.space(8)
        }
        PlainLabel {
          plugin: share.plugin
          id: shareValue
          text: share.plugin.fmtTokens(modelData.out)
          color: share.plugin.dim
          font.pixelSize: Style.font.caption
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
        }
      }
      Meter { plugin: share.plugin; value: 100 * (modelData.out || 0) / share.total; urgentThreshold: -1 }
    }
  }
}
