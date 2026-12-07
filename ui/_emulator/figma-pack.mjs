// Turns <resultDir>/figma.json (exported by the renderer) into compact use_figma
// scripts. Kit structures are collapsed into clean editable layers:
//   octagon pieces (BandH, BandV, 4x Corner) -> one vector
//   clip frame with one rotated rect         -> one clipped polygon vector
//   LowPoly field / Rays holder              -> regenerated in Figma from params
// Usage: node figma-pack.mjs <resultDir> <frameName> <maxBytes>
// Writes <resultDir>/.figma/part-N.js; part-0 creates the root frame and
// placeholders, later parts fill placeholders (run them after part-0 with the
// ids it returns substituted for __ID_k__).
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { join } from 'node:path'

const [dir, frameName, maxBytesArg] = process.argv.slice(2)
const MAX = Number(maxBytesArg || 40000)
const data = JSON.parse(readFileSync(join(dir, 'figma.json'), 'utf8'))
const root = data.find((d) => d.root.n !== 'Dim')?.root ?? data[0].root

const r2 = (v) => Math.round(v * 10) / 10
const hex = (c) => [c.R, c.G, c.B].map((v) => Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, '0')).join('')
const col = (pair) => (pair ? hex(pair[0]) + (pair[1] < 0.999 ? ':' + r2(pair[1]) : '') : 0)

// --- geometry helpers ------------------------------------------------------
function rectCorners(x, y, w, h, rot) {
  const cx = x + w / 2, cy = y + h / 2, a = (rot * Math.PI) / 180
  const cs = Math.cos(a), sn = Math.sin(a)
  return [[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]].map(([px, py]) => [cx + px * cs - py * sn, cy + px * sn + py * cs])
}
function clipPoly(poly, x0, y0, x1, y1) {
  const edges = [
    (p) => p[0] >= x0, (p) => p[0] <= x1, (p) => p[1] >= y0, (p) => p[1] <= y1,
  ]
  const inter = (a, b, k) => {
    const [ax, ay] = a, [bx, by] = b
    if (k < 2) { const X = k === 0 ? x0 : x1; const t = (X - ax) / (bx - ax); return [X, ay + t * (by - ay)] }
    const Y = k === 2 ? y0 : y1; const t = (Y - ay) / (by - ay); return [ax + t * (bx - ax), Y]
  }
  let out = poly
  edges.forEach((inside, k) => {
    const input = out; out = []
    for (let i = 0; i < input.length; i++) {
      const cur = input[i], prev = input[(i + input.length - 1) % input.length]
      if (inside(cur)) { if (!inside(prev)) out.push(inter(prev, cur, k)); out.push(cur) } else if (inside(prev)) out.push(inter(prev, cur, k))
    }
  })
  return out
}
// vector: offset (min corner) + path relative to it
const vec = (name, pts, fill) => {
  const mx = Math.min(...pts.map((p) => p[0])), my = Math.min(...pts.map((p) => p[1]))
  return ['V', name, r2(mx), r2(my), pts.map((p) => `${Math.round((p[0] - mx) * 2) / 2} ${Math.round((p[1] - my) * 2) / 2}`).join(' '), fill]
}

// --- conversion --------------------------------------------------------------
// Node encodings (arrays keep the payload small):
//  F frame: ['F', name, x, y, w, h, rot, fill, radius, stroke, clip, kids]
//  R rect : ['R', name, x, y, w, h, rot, fill, radius, stroke]
//  V vector:['V', name, x, y, path, fill]    (path relative to x, y)
//  T text : ['T', name, x, y, w, h, rot, text, fam, wt, size, color, ax, ay, stroke, wrap]
//  L lowpoly: ['L', x, y, params]   Y rays: ['Y', x, y, params]
const stroke = (st) => (st ? [r2(st[0]), col([st[1], st[2]])] : 0)

function isPlainRect(n) { return n.kids.length === 0 && !n.text && !n.st && !n.r && n.fill }

function convert(n) {
  const kids = []
  const list = n.kids
  for (let i = 0; i < list.length; i++) {
    const k = list[i]
    // octagon: BandH, BandV, Corner x4 (same fill)
    if (k.n === 'BandH' && list[i + 1]?.n === 'BandV' && [2, 3, 4, 5].every((j) => list[i + j]?.n === 'Corner')) {
      const h = k, v = list[i + 1]
      const cut = v.x - h.x
      const x = h.x, y = v.y, w = h.w, hh = v.h
      const pts = [[x + cut, y], [x + w - cut, y], [x + w, y + cut], [x + w, y + hh - cut], [x + w - cut, y + hh], [x + cut, y + hh], [x, y + hh - cut], [x, y + cut]]
      kids.push(['O', r2(x), r2(y), r2(w), r2(hh), r2(cut), col(h.fill)])
      i += 5
      continue
    }
    if (k.attrs && k.attrs.lp) { kids.push(['L', r2(k.x), r2(k.y), k.attrs.lp]); continue }
    if (k.attrs && k.attrs.rays) { kids.push(['Y', r2(k.x), r2(k.y), k.attrs.rays]); continue }
    // clip frame holding one rotated plain rect -> clipped polygon
    if (k.clip && !k.fill && k.kids.length === 1 && isPlainRect(k.kids[0]) && !k.rot) {
      const f = k.kids[0]
      const poly = clipPoly(rectCorners(f.x, f.y, f.w, f.h, f.rot), 0, 0, k.w, k.h).map(([px, py]) => [px + k.x, py + k.y])
      if (poly.length >= 3) kids.push(vec(k.n === 'Clip' || k.n === 'Tri' ? 'Facet' : k.n, poly, col(f.fill)))
      continue
    }
    const c = convertNode(k)
    if (c) kids.push(c)
  }
  return kids
}
function convertNode(k) {
  if (k.text && k.text.s === '' && !k.fill && !k.kids.length) return null
  if (k.text) {
    const t = k.text
    const node = ['T', k.n, r2(k.x + t.x), r2(k.y + t.y), r2(t.w), r2(t.h), r2(k.rot), t.s, t.fam, t.wt, t.size, col(t.color), t.ax[0], t.ay[0], stroke(t.st), t.wrap ? 1 : 0]
    if (k.fill || k.kids.length || k.st) {
      // text sitting on a filled / parent element: wrap in a frame
      return ['F', k.n, r2(k.x), r2(k.y), r2(k.w), r2(k.h), r2(k.rot), col(k.fill), r2(k.r || 0), stroke(k.st), k.clip ? 1 : 0,
        [...convert(k), ['T', 'Text', r2(t.x), r2(t.y), r2(t.w), r2(t.h), 0, t.s, t.fam, t.wt, t.size, col(t.color), t.ax[0], t.ay[0], stroke(t.st), t.wrap ? 1 : 0]]]
    }
    return node
  }
  if (isPlainRect(k)) return ['R', k.n, r2(k.x), r2(k.y), r2(k.w), r2(k.h), r2(k.rot), col(k.fill), 0, 0]
  const f = ['F', k.n, r2(k.x), r2(k.y), r2(k.w), r2(k.h), r2(k.rot), col(k.fill), r2(k.r || 0), stroke(k.st), (k.clip ? 1 : 0) + (k.op !== undefined && k.op < 1 ? ':' + r2(k.op) : ''), convert(k)]
  return f
}

const GENERIC = new Set(['Shape', 'Facet', 'FaceFill', 'Rect', 'Holder', 'Clip', 'Face', 'Gem', 'Corner', 'Diamond'])
function strip(n) {
  if (!Array.isArray(n)) return
  if ((n[0] === 'R' || n[0] === 'V' || n[0] === 'F') && GENERIC.has(n[1])) n[1] = ''
  if (n[0] === 'F') n[11].forEach(strip)
}
const tree = convertNode({ ...root, x: 0, y: 0 })
strip(tree)
tree[1] = frameName

// --- chunking: split big subtrees into placeholder fills ---------------------
const size = (n) => JSON.stringify(n).length
const parts = [] // each: { target: index|null, nodes }
let ph = 0
function split(node) {
  // replace large child frames with placeholders, recursively, until node fits
  if (node[0] !== 'F') return node
  const kids = node[11]
  for (let i = 0; i < kids.length; i++) {
    const k = kids[i]
    if (k[0] === 'F' && size(k) > MAX * 0.6) {
      const id = ph++
      const body = split(k)
      parts.push({ id, kids: body[11] })
      kids[i] = [...body.slice(0, 11), [], id]
    }
  }
  return node
}
// greedy: placeholder any child frame over ~35% budget, then pack groups
function chunk(node) {
  const kids = node[11]
  for (let i = 0; i < kids.length; i++) {
    const k = kids[i]
    if (k[0] === 'F' && size(k) > MAX * 0.35) {
      chunk(k)
      const id = ph++
      parts.push({ id, kids: k[11] })
      kids[i] = [...k.slice(0, 11), [], id]
    }
  }
}
chunk(tree)

const BUILDER = readFileSync(new URL('./figma-builder.js', import.meta.url), 'utf8')
const outDir = join(dir, '.figma')
mkdirSync(outDir, { recursive: true })
const head = `const D=${JSON.stringify(tree)};\n`
writeFileSync(join(outDir, 'part-0.json'), JSON.stringify(tree))
// pack placeholder fills into files up to MAX bytes
let bucket = [], bytes = 0, n = 1
const flush = () => {
  if (!bucket.length) return
  writeFileSync(join(outDir, `part-${n}.json`), JSON.stringify(bucket))
  n++; bucket = []; bytes = 0
}
for (const p of parts) {
  const s = size(p)
  if (bytes + s > MAX) flush()
  bucket.push(p); bytes += s
}
flush()
const sizes = []
for (let i = 0; i < n; i++) sizes.push(readFileSync(join(outDir, `part-${i}.json`)).length)
console.log(JSON.stringify({ parts: n, sizes, placeholders: ph }))
