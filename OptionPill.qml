import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// A choice in one of the panel's grids, with the keyboard cursor.
Button {
  id: pill
  property var plugin: null
  required property string section
  required property int optionIndex
  fontSize: Style.font.caption
  foreground: pill.plugin.fg
  fontFamily: pill.plugin.fontFamily
  horizontalPadding: Style.spacing.xs
  verticalPadding: Style.spacing.controlPaddingY
  bordered: true
  hasCursor: pill.plugin.cursorActive && pill.plugin.focusSection === section && pill.plugin.selectedIndex === optionIndex
  onHovered: function(isHovered) { if (isHovered) pill.plugin.hoverCursor(pill.section, pill.optionIndex) }
}
