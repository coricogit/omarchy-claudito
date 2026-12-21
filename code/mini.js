.pragma library

// Seasonal, festive, and work clothes for the tiny Claudito (the bar icon):
// the 16x16 version of the sprites in sprites.js. "." is transparent.

var HAT_TOP = -3      // rows above the head; the last one covers its top
var OUTFIT_TOP = 8    // rows of the body

var HATS = {
  spring: {
    palette: { p: "#F783AC", w: "#FFFFFF", v: "#B197FC", y: "#FFD43B", g: "#2F9E44", L: "#69DB7C" },
    rows: [
      "................",
      "...p....w....v..",
      "..pyp..wyw..vyv.",
      "..gpggLgwgLggvg."
    ]
  },
  summer: {
    palette: { s: "#F2D388", S: "#E0B84C", k: "#B58B2A", r: "#E03131" },
    rows: [
      "......kkkkk.....",
      ".....sSsSsSs....",
      ".....rrrrrrr....",
      ".sSsSsSsSsSsSsSs"
    ]
  },
  autumn: {
    palette: { c: "#C68642", C: "#A5662B", d: "#6B3F16", s: "#4A2C17", o: "#F76707", O: "#D9480F" },
    rows: [
      ".......ss..o....",
      "......cCcCooo...",
      "....cCcCcCcOc...",
      "..ddddddddddddd."
    ]
  },
  winter: {
    palette: { w: "#F8F9FA", g: "#CED4DA", t: "#1C7ED6", T: "#1864AB" },
    rows: [
      ".......www......",
      "......ttttt.....",
      "....ttTttTttt...",
      "..wgwgwgwgwgwgw."
    ]
  },
  christmas: {
    palette: { r: "#E03131", d: "#A61E1E", w: "#F8F9FA", g: "#DEE2E6" },
    rows: [
      "........rrw.....",
      "......rrrdw.....",
      "....rrrrrr......",
      "..wwwwwwwwwwww.."
    ]
  },
  halloween: {
    palette: { p: "#2B1B3D", v: "#5F3DC4", o: "#F76707", y: "#FFD43B" },
    rows: [
      ".......pp.......",
      "......pppp......",
      "....ppvvvvpp....",
      "..pppooyyooppp.."
    ]
  },
  muertos: {
    palette: { o: "#F76707", y: "#FFD43B", m: "#E64980", t: "#20C997", w: "#F8F9FA" },
    rows: [
      "....o..m..o.....",
      "...oyo.w.oyo....",
      "..t.o.mwm.o.t...",
      "..oymtoytoymo..."
    ]
  },
  patrias: {
    palette: { g: "#2B8A3E", w: "#F8F9FA", r: "#E03131", y: "#F0C419", b: "#8C5A2B" },
    rows: [
      ".....gggggg.....",
      "....ggwwwwgg....",
      "..bbbbbbbbbbbb..",
      ".ggggwwwwwwrrrr."
    ]
  },
  valentine: {
    palette: { r: "#F03E3E", p: "#FF8787", w: "#FFF0F6" },
    rows: [
      "....rr..rr......",
      "...rprrrpr......",
      "....rrrrr.......",
      ".....rrr........"
    ]
  }
}

var WORK_HATS = {
  hardhat: {
    palette: { y: "#FCC419", d: "#E67700", w: "#FFF3BF" },
    rows: [
      ".....yyyyyy.....",
      "...yywyyyyyyy...",
      "..yyyyyyyyyyyy..",
      ".dddddddddddddd."
    ]
  },
  miner: {
    palette: { d: "#3B4252", b: "#4C566A", y: "#FFD43B", w: "#FFF9DB" },
    rows: [
      ".....bbbbbb.....",
      "....bbbywbbb....",
      "...bbbbbbbbbb...",
      "..dddddddddddd.."
    ]
  },
  detective: {
    palette: { c: "#8D6E63", d: "#5D4037", b: "#A1887F" },
    rows: [
      ".....cccccc.....",
      "....ccbbbbcc....",
      "...dddddddddd...",
      ".ccddddddddddcc."
    ]
  },
  explorer: {
    palette: { s: "#C2B280", d: "#8B7D5B", g: "#2F9E44" },
    rows: [
      ".....ssssss.....",
      "....ssssssss....",
      "...gggggggggg...",
      ".dddddddddddddd."
    ]
  },
  captain: {
    palette: { w: "#F8F9FA", n: "#1C2E4A", y: "#FFD43B", d: "#111A2B" },
    rows: [
      "....wwwwwwww....",
      "...wwwwyywwww...",
      "...nnnnnnnnnn...",
      "..dddddddddddd.."
    ]
  },
  wizard: {
    palette: { p: "#5F3DC4", d: "#3B2280", y: "#FFD43B" },
    rows: [
      ".......pp.......",
      "......ppyp......",
      "....pppppppp....",
      ".dddddddddddddd."
    ]
  },
  beret: {
    palette: { r: "#C92A2A", d: "#861818", k: "#1A1A1A" },
    rows: [
      ".......kk.......",
      "....rrrrrrrr....",
      "...rrrrrrrrrr...",
      "...dddddddddd..."
    ]
  },
  beanie: {
    palette: { b: "#4DABF7", d: "#1C7ED6", w: "#E7F5FF" },
    rows: [
      ".......ww.......",
      "....bbbbbbbb....",
      "...bbdbbbdbbb...",
      "...dddddddddd..."
    ]
  },
  party: {
    palette: { m: "#E64980", y: "#FFD43B", c: "#22B8CF", w: "#F8F9FA" },
    rows: [
      ".......ww.......",
      "......myym......",
      ".....mccccm.....",
      "....mmyyyymm...."
    ]
  }
}

var OUTFITS = {
  spring: {
    palette: { g: "#69DB7C", G: "#2F9E44", y: "#FFD43B", p: "#F783AC" },
    rows: [
      "...G.........G..",
      "...GgggpypgggG..",
      ".Gggggggggggggg."
    ]
  },
  summer: {
    palette: { b: "#15AABF", c: "#E3FAFC", y: "#FFD43B", p: "#FF8FB8" },
    rows: [
      ".bbbbcc...ccbbb.",
      ".bybbbbcccbbbpb.",
      ".bbbpbbbcbbybbb."
    ]
  },
  autumn: {
    palette: { m: "#8C2F39", z: "#F2B134" },
    rows: [
      ".mmmmmmmmmmmmmm.",
      ".mzmzmzmzmzmzmz.",
      ".mmmmmmmmmmmmmm."
    ]
  },
  winter: {
    palette: { r: "#E03131", w: "#F8F9FA", d: "#8E1B1B" },
    rows: [
      ".rrwwrrwwrrwwrr.",
      ".dddddddddddddd.",
      ".........drrd..."
    ]
  },
  christmas: {
    palette: { r: "#E03131", g: "#2F9E44", w: "#F8F9FA", y: "#FFD43B" },
    rows: [
      ".rrwwrrwwrrwwrr.",
      ".ggyggrrggyggrr.",
      ".wwwwwwwwwwwwww."
    ]
  },
  halloween: {
    palette: { k: "#2B1B3D", o: "#F76707", v: "#7950F2" },
    rows: [
      ".kkkkvvvvvvkkkk.",
      ".kkoovvvvvvookk.",
      ".kkkkkkkkkkkkkk."
    ]
  },
  muertos: {
    palette: { k: "#1A1B26", w: "#F8F9FA", o: "#F76707", m: "#E64980" },
    rows: [
      ".kkwwkkoowwkkmk.",
      ".kwwwwkmmkwwwwk.",
      ".kkwwkkoowwkkmk."
    ]
  },
  patrias: {
    palette: { g: "#2B8A3E", w: "#F8F9FA", r: "#E03131", y: "#F0C419" },
    rows: [
      ".gggggwwwwrrrrr.",
      ".ggggwwyywwrrrr.",
      ".gggggwwwwrrrrr."
    ]
  },
  valentine: {
    palette: { p: "#F783AC", r: "#E03131", w: "#FFF0F6" },
    rows: [
      ".ppppprrrpppppp.",
      ".ppppprwrpppppp.",
      ".ppppppwppppppp."
    ]
  }
}

// A third darker, like the shaded left side of the body.
function shade(hex) {
  var out = "#"
  for (var i = 1; i < 7; i += 2) {
    var v = Math.round(parseInt(hex.slice(i, i + 2), 16) / 1.3).toString(16)
    out += v.length < 2 ? "0" + v : v
  }
  return out
}

function add(out, sprite, top, shaded) {
  for (var y = 0; y < sprite.rows.length; y++)
    for (var x = 0; x < sprite.rows[y].length; x++) {
      var ch = sprite.rows[y][x]
      if (ch === ".") continue
      var c = sprite.palette[ch]
      out.push([x, top + y, shaded && x === 1 ? shade(c) : c])
    }
}

function hasHat(hat, workHat) {
  return !!(workHat && WORK_HATS[workHat]) || !!(hat && HATS[hat])
}

// [[x, y, color], ...] for MiniClaudito. `hat` and `outfit` are seasons or
// special dates, or "" for none. `workHat` (optional) takes priority over `hat`.
function clothes(hat, outfit, workHat) {
  var out = []
  if (OUTFITS[outfit]) add(out, OUTFITS[outfit], OUTFIT_TOP, true)
  if (workHat && WORK_HATS[workHat]) add(out, WORK_HATS[workHat], HAT_TOP, false)
  else if (HATS[hat]) add(out, HATS[hat], HAT_TOP, false)
  return out
}
