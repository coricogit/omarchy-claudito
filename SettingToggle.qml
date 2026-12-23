import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// A toggle for one of the buddy's settings, with the keyboard cursor.
Toggle {
  id: settingToggle
  property var plugin: null
  readonly property var buddySettings: settingToggle.plugin.buddyStore
  required property string name
  width: parent ? parent.width : 0
  checked: settingToggle.buddySettings[name] === true
  hasCursor: settingToggle.plugin.cursorActive && settingToggle.plugin.focusSection === name
  foreground: settingToggle.plugin.fg
  fontFamily: settingToggle.plugin.fontFamily
  // "answer" also has a hook to connect: NotifySection sets it.
  onClicked: if (name !== "answer") settingToggle.buddySettings.set(name, !settingToggle.buddySettings[name])
  onHovered: function(isHovered) { if (isHovered) settingToggle.plugin.hoverCursor(settingToggle.name, -1) }
}
