import QtQuick

// Dual concentric quota arc (5-hour outer, 7-day inner) for Claudito Hero.
// Zero internal timers; repaints only when percentages or theme colors change.
Canvas {
  id: qring

  property real fivePct: -1
  property real weekPct: -1
  property color outerColor: "#77baf3"
  property color innerColor: "#a9c972"
  property color trackColor: "#333333"

  implicitWidth: 64
  implicitHeight: 64
  renderStrategy: Canvas.Cooperative

  onFivePctChanged: if (visible) requestPaint()
  onWeekPctChanged: if (visible) requestPaint()
  onOuterColorChanged: if (visible) requestPaint()
  onInnerColorChanged: if (visible) requestPaint()
  onTrackColorChanged: if (visible) requestPaint()
  onWidthChanged: if (visible) requestPaint()
  onVisibleChanged: if (visible) requestPaint()

  onPaint: {
    var ctx = getContext("2d")
    ctx.clearRect(0, 0, width, height)
    var s = Math.min(width, height)
    if (s <= 8) return
    var cx = width / 2, cy = height / 2
    var start = Math.PI * 0.75
    var sweep = Math.PI * 1.50
    var oThick = Math.max(4, s * 0.085)
    var iThick = Math.max(3, s * 0.065)
    var oR = s / 2 - oThick / 2 - 2
    var iR = oR - oThick - 3

    ctx.lineCap = "round"
    ctx.lineWidth = oThick
    ctx.strokeStyle = trackColor
    ctx.beginPath(); ctx.arc(cx, cy, oR, start, start + sweep); ctx.stroke()

    if (fivePct >= 0) {
      var f5 = Math.max(0.02, Math.min(1, fivePct / 100))
      ctx.strokeStyle = outerColor
      ctx.beginPath(); ctx.arc(cx, cy, oR, start, start + sweep * f5); ctx.stroke()
    }

    if (iR > 4) {
      ctx.lineWidth = iThick
      ctx.strokeStyle = trackColor
      ctx.beginPath(); ctx.arc(cx, cy, iR, start, start + sweep); ctx.stroke()
      if (weekPct >= 0) {
        var f7 = Math.max(0.02, Math.min(1, weekPct / 100))
        ctx.strokeStyle = innerColor
        ctx.beginPath(); ctx.arc(cx, cy, iR, start, start + sweep * f7); ctx.stroke()
      }
    }
  }
}
