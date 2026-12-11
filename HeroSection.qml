import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ui"

// The panel's top: the live buddy and what it's doing. The quota ring shows
// here only off the Now tab, where the quota cards aren't; the gear opens the
// buddy's settings.
Item {
  id: part
  required property var plugin
  readonly property var claude: part.plugin.clauditoState
  readonly property var strings: part.plugin.translations
  width: parent.width
  implicitHeight: Math.max(heroBuddy.height, heroLabels.implicitHeight, quotaBox.height)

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
    anchors.right: quotaBox.visible ? quotaBox.left : buddyButton.left
    anchors.rightMargin: Style.space(8)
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
  }

  // Dual-Arc 5h / 7d Quota Ring
  Item {
    id: quotaBox
    visible: part.plugin.activeTab !== "now" && (part.plugin.fivePct >= 0 || part.plugin.weekPct >= 0)
    width: Style.space(58)
    height: width
    anchors.right: buddyButton.left
    anchors.rightMargin: Style.space(6)
    anchors.verticalCenter: parent.verticalCenter

    QuotaRing {
      anchors.fill: parent
      fivePct: part.plugin.fivePct
      weekPct: part.plugin.weekPct
      outerColor: part.plugin.fivePct >= 80 || part.plugin.runningOut ? Commons.Color.urgent : Commons.Color.accent
      innerColor: part.plugin.weekPct >= 80 || part.plugin.weekAhead ? Commons.Color.warning : Commons.Util.alpha(part.plugin.fg, 0.72)
      trackColor: Commons.Util.alpha(part.plugin.fg, 0.14)
    }

    PlainLabel {
      plugin: part.plugin
      anchors.centerIn: parent
      text: part.plugin.fivePct >= 0 ? part.plugin.pctText(part.plugin.fivePct) : part.plugin.pctText(part.plugin.weekPct)
      font.pixelSize: Style.font.caption
      font.bold: true
      color: part.plugin.strained ? Commons.Color.urgent : part.plugin.fg
    }
  }

  PanelActionButton {
    id: buddyButton
    anchors.right: refreshButton.left
    anchors.top: parent.top
    iconText: part.plugin.activeTab === "buddy" ? "󰅖" : "󰒓"
    tooltipText: part.plugin.activeTab === "buddy" ? part.strings.t("buddy.back") : part.strings.t("buddy.settings")
    foreground: part.plugin.activeTab === "buddy" ? Commons.Color.accent : part.plugin.fg
    fontFamily: part.plugin.fontFamily
    onClicked: part.plugin.activeTab = part.plugin.activeTab === "buddy" ? "now" : "buddy"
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
