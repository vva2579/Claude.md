// Procedural low-poly game scene used as the in-game backdrop for previews:
// faceted sky, mountains, hills, trees, a blocky avatar and a generic top bar.
export function sceneSVG(w, h, seed = 7) {
  let s = seed
  const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647)
  const hsl = (hh, ss, ll) => `hsl(${hh},${ss}%,${ll}%)`
  const out = []
  const poly = (pts, fill) => out.push(`<polygon points="${pts.map((p) => p.map((v) => v.toFixed(1)).join(',')).join(' ')}" fill="${fill}"/>`)

  // sky: big facets in vertical bands
  const cols = 8, rows = 4
  const gx = w / cols, gy = (h * 0.55) / rows
  const grid = []
  for (let r = 0; r <= rows; r++) {
    grid.push([])
    for (let c = 0; c <= cols; c++) {
      const jx = c === 0 || c === cols ? 0 : (rnd() - 0.5) * gx * 0.6
      const jy = r === 0 || r === rows ? 0 : (rnd() - 0.5) * gy * 0.6
      grid[r].push([c * gx + jx, r * gy + jy])
    }
  }
  for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) {
    const a = grid[r][c], b = grid[r][c + 1], d = grid[r + 1][c], e = grid[r + 1][c + 1]
    const base = 62 + (r / rows) * 16
    poly([a, b, e], hsl(200 + rnd() * 6, 70, base + rnd() * 4))
    poly([a, e, d], hsl(200 + rnd() * 6, 70, base + 2 + rnd() * 4))
  }
  // sun
  const sx = w * 0.8, sy = h * 0.16, sr = h * 0.07
  const sun = []
  for (let i = 0; i < 8; i++) sun.push([sx + Math.cos((i / 8) * Math.PI * 2) * sr, sy + Math.sin((i / 8) * Math.PI * 2) * sr])
  for (let i = 0; i < 8; i++) poly([[sx, sy], sun[i], sun[(i + 1) % 8]], hsl(45, 100, 66 + (i % 2) * 6))

  // mountain ridges
  const ridge = (baseY, amp, n, hue, sat, light) => {
    const pts = []
    for (let i = 0; i <= n; i++) pts.push([(i / n) * w, baseY - (i % 2 ? amp * (0.6 + rnd() * 0.5) : amp * rnd() * 0.35)])
    for (let i = 0; i < n; i++) {
      const a = pts[i], b = pts[i + 1]
      const m = [(a[0] + b[0]) / 2 + (rnd() - 0.5) * 30, baseY + 40]
      poly([a, b, m], hsl(hue, sat, light + (a[1] < b[1] ? 6 : -4)))
      poly([a, m, [a[0], h * 0.75]], hsl(hue, sat, light - 3))
      poly([b, m, [b[0], h * 0.75]], hsl(hue, sat, light + 2))
      poly([a, [a[0], h * 0.75], [b[0], h * 0.75], b], hsl(hue, sat, light - 1))
      poly([a, b, m], hsl(hue, sat, light + (i % 2 ? 7 : -2)))
    }
  }
  ridge(h * 0.5, h * 0.22, 9, 230, 22, 52)
  ridge(h * 0.6, h * 0.14, 12, 150, 32, 42)

  // ground facets
  const gcols = 14, grows = 5
  const g0 = h * 0.66
  const gg = []
  for (let r = 0; r <= grows; r++) {
    gg.push([])
    for (let c = 0; c <= gcols; c++) {
      const jx = c === 0 || c === gcols ? 0 : (rnd() - 0.5) * (w / gcols) * 0.5
      const jy = r === 0 || r === grows ? 0 : (rnd() - 0.5) * 18
      const yy = g0 + Math.pow(r / grows, 1.4) * (h - g0)
      gg[r].push([(c / gcols) * w + jx, yy + jy])
    }
  }
  for (let r = 0; r < grows; r++) for (let c = 0; c < gcols; c++) {
    const a = gg[r][c], b = gg[r][c + 1], d = gg[r + 1][c], e = gg[r + 1][c + 1]
    poly([a, b, e], hsl(105 + rnd() * 10, 48, 44 + rnd() * 6))
    poly([a, e, d], hsl(105 + rnd() * 10, 48, 40 + rnd() * 6))
  }
  // trees
  const tree = (x, y, sc) => {
    out.push(`<rect x="${x - 4 * sc}" y="${y - 14 * sc}" width="${8 * sc}" height="${16 * sc}" fill="#6b4a2f"/>`)
    for (let i = 0; i < 2; i++) {
      const ty = y - 12 * sc - i * 22 * sc, tw = (30 - i * 7) * sc, th = 40 * sc
      poly([[x, ty - th], [x - tw, ty], [x, ty]], hsl(140, 45, 30 + i * 3))
      poly([[x, ty - th], [x + tw, ty], [x, ty]], hsl(140, 45, 38 + i * 3))
    }
  }
  const trees = []
  for (let i = 0; i < 16; i++) trees.push([rnd() * w, g0 + 10 + rnd() * (h - g0) * 0.6])
  trees.sort((a, b) => a[1] - b[1]).forEach(([x, y]) => {
    if (Math.abs(x - w / 2) < w * 0.08) return
    tree(x, y, 0.8 + ((y - g0) / (h - g0)) * 1.8)
  })
  // blocky avatar
  const u = h / 90, ax = w / 2, ay = h * 0.86
  const box = (x, y, bw, bh, c1, c2) => {
    out.push(`<rect x="${x}" y="${y}" width="${bw}" height="${bh}" fill="${c1}"/>`)
    out.push(`<rect x="${x + bw * 0.62}" y="${y}" width="${bw * 0.38}" height="${bh}" fill="${c2}"/>`)
  }
  out.push(`<ellipse cx="${ax}" cy="${ay + 1}" rx="${u * 6}" ry="${u * 1.2}" fill="rgba(0,0,0,.25)"/>`)
  box(ax - u * 2, ay - u * 8, u * 1.9, u * 8, '#2f4a7a', '#263d66')
  box(ax + u * 0.1, ay - u * 8, u * 1.9, u * 8, '#2f4a7a', '#263d66')
  box(ax - u * 2, ay - u * 16, u * 4, u * 8, '#e0614b', '#c44f3b')
  box(ax - u * 4, ay - u * 16, u * 1.9, u * 7.5, '#f3c99a', '#ddb385')
  box(ax + u * 2.1, ay - u * 16, u * 1.9, u * 7.5, '#f3c99a', '#ddb385')
  box(ax - u * 1.6, ay - u * 20.2, u * 3.2, u * 4, '#f3c99a', '#ddb385')

  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" shape-rendering="crispEdges">${out.join('')}</svg>`
}

// Generic top bar: two rounded buttons top-left, like the in-game menu buttons.
export function topbarHTML() {
  const btn = (x, inner) => `<div style="position:absolute;left:${x}px;top:12px;width:44px;height:44px;border-radius:22px;background:rgba(18,21,26,.72);display:flex;align-items:center;justify-content:center;">${inner}</div>`
  const menu = `<div style="width:18px;height:18px;border:3px solid #fff;border-radius:4px;transform:rotate(15deg)"></div>`
  const chat = `<div style="width:20px;height:16px;border:3px solid #fff;border-radius:6px 6px 6px 2px"></div>`
  return `<div style="position:absolute;left:0;top:0;right:0;height:58px;z-index:100000;pointer-events:none">${btn(12, menu)}${btn(64, chat)}</div>`
}
