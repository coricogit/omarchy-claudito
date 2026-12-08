import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// A thin bar filled to `value` percent, urgent from 80.
Rectangle {
  id: self
  property var plugin: null
  property real value: 0
  property real urgentThreshold: 80
  width: parent ? parent.width : 0
  height: Style.space(4)
  radius: Style.cornerRadius > 0 ? height / 2 : 0
  color: Commons.Util.alpha(self.plugin.fg, 0.12)
  Rectangle {
    width: parent.width * Math.max(0, Math.min(100, parent.value)) / 100
    height: parent.height
    radius: parent.radius
    color: (parent.urgentThreshold >= 0 && parent.value >= parent.urgentThreshold) ? Commons.Color.urgent : self.plugin.coral
  }
}
