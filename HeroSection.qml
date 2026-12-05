import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// The panel's top: the live buddy, what it's doing and the account.
Item {
  id: part
  required property var plugin
  readonly property var claude: part.plugin.clauditoState
  readonly property var strings: part.plugin.translations
  width: parent.width
  implicitHeight: Math.max(heroBuddy.height, heroLabels.implicitHeight)

  Character {
    id: heroBuddy
    width: Style.space(84)
    height: Style.space(70)
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    mode: part.claude.shownMode
    hat: part.claude.shownMode === "sleep" ? "nightcap" : part.claude.hat
    seasonHat: part.plugin.seasonHat
    seasonOutfit: part.plugin.seasonOutfit
    colors: part.plugin.skinColors
    limitPercent: part.claude.limitPct
  }

  Column {
    id: heroLabels
    anchors.left: heroBuddy.right
    anchors.leftMargin: Style.space(10)
    anchors.right: refreshButton.left
    anchors.rightMargin: Style.space(6)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(2)

    PlainLabel {
      plugin: part.plugin
      text: part.plugin.planName()
      font.pixelSize: Style.font.title
      font.bold: true
      width: parent.width
    }
    PlainLabel {
      plugin: part.plugin
      text: part.claude.label
      font.pixelSize: Style.font.bodySmall
      width: parent.width
    }
    PlainLabel {
      plugin: part.plugin
      visible: part.claude.project !== "" && part.claude.mode !== "sleep"
      text: part.claude.project
      color: part.plugin.dim
      font.pixelSize: Style.font.caption
      width: parent.width
    }
    PlainLabel {
      plugin: part.plugin
      visible: !!part.plugin.account.email
      text: part.plugin.showEmail ? String(part.plugin.account.email || "") : part.plugin.maskEmail(part.plugin.account.email)
      color: part.plugin.dim
      font.pixelSize: Style.font.caption
      elide: Text.ElideMiddle
      width: parent.width

      MouseArea {
        id: emailMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: part.plugin.showEmail = !part.plugin.showEmail
        PanelToolTip {
          visible: emailMouse.containsMouse
          text: part.plugin.showEmail ? part.strings.t("hideEmail") : part.strings.t("showEmail")
          fontFamily: part.plugin.fontFamily
        }
      }
    }
    PlainLabel {
      plugin: part.plugin
      visible: !!part.plugin.account.loginExpiresAt
      text: part.plugin.account.loginExpiresAt
        ? part.strings.t("loginUntil").arg(new Date(part.plugin.account.loginExpiresAt).toLocaleDateString(Qt.locale(Commons.I18n.formatLocale), "d MMM yyyy"))
        : ""
      color: part.plugin.dim
      font.pixelSize: Style.font.caption
      width: parent.width
    }
  }

  PanelActionButton {
    id: refreshButton
    anchors.right: parent.right
    anchors.top: parent.top
    iconText: "󰑐"
    tooltipText: part.strings.t("refresh")
    foreground: part.plugin.fg
    fontFamily: part.plugin.fontFamily
    onClicked: part.plugin.refresh()
  }
}
