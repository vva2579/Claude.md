// Renders emulator snapshots with three.js: Roblox part shapes and
// materials, PointLights, ParticleEmitters (simulated here from their
// properties), Trails and Neon bloom.
import * as THREE from 'three'
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js'
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js'
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js'
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js'
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js'
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js'

// MeshPart geometry from the Blender export, keyed by object name
const MESHES = {}
export async function loadMeshes(url) {
  if (!url) return
  const gltf = await new GLTFLoader().loadAsync(url)
  gltf.scene.traverse((o) => {
    if (!o.isMesh) return
    const g = o.geometry.clone()
    g.computeBoundingBox()
    const c = g.boundingBox.getCenter(new THREE.Vector3())
    g.translate(-c.x, -c.y, -c.z)
    g.computeBoundingBox()
    const s = g.boundingBox.getSize(new THREE.Vector3())
    const name = (o.parent && o.parent.type === 'Object3D' && o.name.startsWith(o.parent.name)) ? o.parent.name : o.name
    MESHES[name] = { geo: g, size: [s.x || 1e-3, s.y || 1e-3, s.z || 1e-3] }
  })
}

// ------------------------------------------------------------ helpers
const cfMatrix = (c) => new THREE.Matrix4().set(
  c[3], c[4], c[5], c[0],
  c[6], c[7], c[8], c[1],
  c[9], c[10], c[11], c[2],
  0, 0, 0, 1)
const col = (c) => new THREE.Color().setRGB(c[0], c[1], c[2], THREE.SRGBColorSpace)
function seqAt(seq, t) {
  if (!seq || !seq.length) return 0
  if (t <= seq[0][0]) return seq[0][1]
  for (let i = 1; i < seq.length; i++) {
    if (t <= seq[i][0]) {
      const a = seq[i - 1], b = seq[i]
      const k = (t - a[0]) / Math.max(1e-6, b[0] - a[0])
      return a[1] + (b[1] - a[1]) * k
    }
  }
  return seq[seq.length - 1][1]
}
function cseqAt(seq, t) {
  if (t <= seq[0][0]) return seq[0][1]
  for (let i = 1; i < seq.length; i++) {
    if (t <= seq[i][0]) {
      const a = seq[i - 1], b = seq[i]
      const k = (t - a[0]) / Math.max(1e-6, b[0] - a[0])
      return [0, 1, 2].map((j) => a[1][j] + (b[1][j] - a[1][j]) * k)
    }
  }
  return seq[seq.length - 1][1]
}
// deterministic RNG so renders are reproducible
let seed = 12345
const rnd = () => { seed = (seed * 1664525 + 1013904223) >>> 0; return seed / 4294967296 }
const rr = (r) => r[0] + (r[1] - r[0]) * rnd()

// ------------------------------------------------------------ textures
function canvasTex(w, h, draw, srgb = true) {
  const c = document.createElement('canvas')
  c.width = w; c.height = h
  draw(c.getContext('2d'), w, h)
  const t = new THREE.CanvasTexture(c)
  if (srgb) t.colorSpace = THREE.SRGBColorSpace
  return t
}
const TEX = {}
TEX.face = canvasTex(256, 128, (g, w, h) => {
  g.fillStyle = 'rgba(0,0,0,0)'; g.fillRect(0, 0, w, h)
  g.fillStyle = '#1b1b1b'
  g.beginPath(); g.ellipse(w * 0.4, h * 0.38, 9, 15, 0, 0, Math.PI * 2); g.fill()
  g.beginPath(); g.ellipse(w * 0.6, h * 0.38, 9, 15, 0, 0, Math.PI * 2); g.fill()
  g.lineWidth = 7; g.lineCap = 'round'; g.strokeStyle = '#1b1b1b'
  g.beginPath(); g.arc(w * 0.5, h * 0.5, 30, Math.PI * 0.18, Math.PI * 0.82); g.stroke()
})
TEX.sparkle = canvasTex(128, 128, (g, w, h) => {
  const cx = w / 2, cy = h / 2
  const rg = g.createRadialGradient(cx, cy, 0, cx, cy, w / 2)
  rg.addColorStop(0, 'rgba(255,255,255,1)'); rg.addColorStop(0.18, 'rgba(255,255,255,0.55)'); rg.addColorStop(1, 'rgba(255,255,255,0)')
  g.fillStyle = rg; g.fillRect(0, 0, w, h)
  g.fillStyle = 'rgba(255,255,255,1)'
  for (const [ax, ay] of [[1, 0], [0, 1]]) {
    g.beginPath()
    g.moveTo(cx - ax * w * 0.48, cy - ay * h * 0.48)
    g.lineTo(cx + ay * 5, cy + ax * 5)
    g.lineTo(cx + ax * w * 0.48, cy + ay * h * 0.48)
    g.lineTo(cx - ay * 5, cy - ax * 5)
    g.closePath(); g.fill()
  }
})
TEX.soft = canvasTex(128, 128, (g, w, h) => {
  const rg = g.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2)
  rg.addColorStop(0, 'rgba(255,255,255,1)'); rg.addColorStop(0.45, 'rgba(255,255,255,0.6)'); rg.addColorStop(1, 'rgba(255,255,255,0)')
  g.fillStyle = rg; g.fillRect(0, 0, w, h)
})
TEX.fire = canvasTex(128, 128, (g, w, h) => {
  const rg = g.createRadialGradient(w / 2, h * 0.58, 0, w / 2, h * 0.55, w * 0.46)
  rg.addColorStop(0, 'rgba(255,255,255,1)'); rg.addColorStop(0.35, 'rgba(255,255,255,0.75)'); rg.addColorStop(1, 'rgba(255,255,255,0)')
  g.fillStyle = rg
  g.beginPath(); g.moveTo(w / 2, h * 0.04)
  g.bezierCurveTo(w * 0.95, h * 0.5, w * 0.9, h * 0.98, w / 2, h * 0.98)
  g.bezierCurveTo(w * 0.1, h * 0.98, w * 0.05, h * 0.5, w / 2, h * 0.04)
  g.fill()
})
TEX.smoke = canvasTex(128, 128, (g, w, h) => {
  for (let i = 0; i < 7; i++) {
    const x = w * (0.3 + 0.4 * Math.sin(i * 2.1) * 0.5 + 0.2), y = h * (0.3 + 0.4 * Math.cos(i * 1.7) * 0.5 + 0.2)
    const rg = g.createRadialGradient(x, y, 0, x, y, w * 0.35)
    rg.addColorStop(0, 'rgba(255,255,255,0.45)'); rg.addColorStop(1, 'rgba(255,255,255,0)')
    g.fillStyle = rg; g.fillRect(0, 0, w, h)
  }
})
function particleTex(name) {
  name = (name || '').toLowerCase()
  if (name.includes('sparkle')) return TEX.sparkle
  if (name.includes('fire')) return TEX.fire
  if (name.includes('smoke')) return TEX.smoke
  return TEX.soft
}
// Roblox Wood: light grain stripes
TEX.wood = canvasTex(256, 256, (g, w, h) => {
  g.fillStyle = '#ffffff'; g.fillRect(0, 0, w, h)
  for (let i = 0; i < 40; i++) {
    const y = (i / 40) * h + Math.sin(i * 3.3) * 3
    g.strokeStyle = `rgba(0,0,0,${0.05 + 0.07 * ((i * 7) % 3) / 2})`
    g.lineWidth = 1 + (i % 3)
    g.beginPath(); g.moveTo(0, y)
    for (let x = 0; x <= w; x += 16) g.lineTo(x, y + Math.sin(x * 0.03 + i) * 2.5)
    g.stroke()
  }
})
TEX.wood.wrapS = TEX.wood.wrapT = THREE.RepeatWrapping

// ------------------------------------------------------------ geometry
function wedgeGeometry() {
  // Roblox WedgePart, unit size: full bottom (y=-.5) and back (z=+.5) faces,
  // slope from the top-back edge down to the bottom-front edge.
  const v = [
    [-0.5, -0.5, -0.5], [0.5, -0.5, -0.5], [0.5, -0.5, 0.5], [-0.5, -0.5, 0.5], // bottom
    [-0.5, 0.5, 0.5], [0.5, 0.5, 0.5], // top-back edge
  ]
  const tris = [
    [0, 2, 1], [0, 3, 2], // bottom
    [3, 5, 2], [3, 4, 5], // back
    [0, 1, 5], [0, 5, 4], // slope
    [0, 4, 3], // left
    [1, 2, 5], // right
  ]
  const pos = []
  for (const t of tris) for (const i of t) pos.push(...v[i])
  const g = new THREE.BufferGeometry()
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3))
  g.computeVertexNormals()
  return g
}
function cornerWedgeGeometry() {
  // Roblox CornerWedgePart: apex above the (+x, -z) corner... approximated:
  const v = [[-0.5, -0.5, -0.5], [0.5, -0.5, -0.5], [0.5, -0.5, 0.5], [-0.5, -0.5, 0.5], [0.5, 0.5, -0.5]]
  const tris = [[0, 2, 1], [0, 3, 2], [0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]]
  const pos = []
  for (const t of tris) for (const i of t) pos.push(...v[i])
  const g = new THREE.BufferGeometry()
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3))
  g.computeVertexNormals()
  return g
}
const GEO = {
  box: new THREE.BoxGeometry(1, 1, 1),
  wedge: wedgeGeometry(),
  corner: cornerWedgeGeometry(),
  cyl: new THREE.CylinderGeometry(0.5, 0.5, 1, 24).rotateZ(Math.PI / 2),
  ball: new THREE.SphereGeometry(0.5, 24, 16),
}

function makeMaterial(p, envMap) {
  const color = col(p.color)
  const opacity = 1 - p.tr
  const transparent = p.tr > 0.001
  const m = p.mat
  if (m === 'Neon') {
    const c = color.clone().multiplyScalar(2.4)
    return new THREE.MeshBasicMaterial({ color: c, transparent, opacity, depthWrite: !transparent, toneMapped: false })
  }
  if (m === 'ForceField') {
    return new THREE.MeshBasicMaterial({ color: color.clone().multiplyScalar(1.6), transparent: true, opacity: 0.35 * opacity, blending: THREE.AdditiveBlending, depthWrite: false, toneMapped: false })
  }
  const opts = { color, transparent, opacity, envMap, flatShading: p.shape === 'Block' || p.class === 'WedgePart' || p.class === 'MeshPart', depthWrite: !transparent || opacity > 0.6 }
  if (m === 'Metal' || m === 'DiamondPlate' || m === 'CorrodedMetal') return new THREE.MeshStandardMaterial({ ...opts, metalness: 0.75, roughness: 0.32, envMapIntensity: 1.1 })
  if (m === 'Foil') return new THREE.MeshStandardMaterial({ ...opts, metalness: 0.9, roughness: 0.18, envMapIntensity: 1.2 })
  if (m === 'Glass') return new THREE.MeshPhysicalMaterial({ ...opts, transparent: true, opacity: Math.max(0.25, opacity * 0.75), metalness: 0.1, roughness: 0.05, envMapIntensity: 1.5, clearcoat: 1 })
  if (m === 'Wood' || m === 'WoodPlanks') return new THREE.MeshStandardMaterial({ ...opts, map: TEX.wood, roughness: 0.85, metalness: 0, envMapIntensity: 0.4 })
  if (m === 'Fabric' || m === 'Slate' || m === 'Granite' || m === 'Concrete' || m === 'Cobblestone' || m === 'Sand' || m === 'Grass')
    return new THREE.MeshStandardMaterial({ ...opts, roughness: 0.95, metalness: 0, envMapIntensity: 0.3 })
  if (m === 'Marble') return new THREE.MeshStandardMaterial({ ...opts, roughness: 0.4, metalness: 0, envMapIntensity: 0.6 })
  if (m === 'SmoothPlastic') return new THREE.MeshStandardMaterial({ ...opts, roughness: 0.45, metalness: 0, envMapIntensity: 0.5 })
  return new THREE.MeshStandardMaterial({ ...opts, roughness: 0.6, metalness: 0, envMapIntensity: 0.45 })
}

// ------------------------------------------------------------ view
export class View {
  constructor(canvas, { width, height, background = 'studio', bloom = 0.55, shadows = true }) {
    this.renderer = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true, alpha: false })
    this.renderer.setPixelRatio(1)
    this.renderer.setSize(width, height, false)
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping
    this.renderer.toneMappingExposure = 1.0
    this.renderer.shadowMap.enabled = shadows
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap
    this.scene = new THREE.Scene()
    const pm = new THREE.PMREMGenerator(this.renderer)
    this.env = pm.fromScene(new RoomEnvironment(this.renderer), 0.04).texture
    this.camera = new THREE.PerspectiveCamera(38, width / height, 0.1, 500)
    this.meshes = new Map()
    this.lightPool = []
    this.particles = new Map() // emitter id -> state
    this.trails = new Map()
    this.sprites = []
    this.trailMeshes = []
    this.setBackground(background)
    // lights
    const hemi = new THREE.HemisphereLight(0xdfe9ff, 0x4a4036, 1.15)
    this.scene.add(hemi)
    const sun = new THREE.DirectionalLight(0xfff3e0, 2.1)
    sun.position.set(-6, 14, -9)
    sun.castShadow = shadows
    sun.shadow.mapSize.set(2048, 2048)
    Object.assign(sun.shadow.camera, { left: -8, right: 8, top: 10, bottom: -4, near: 1, far: 40 })
    sun.shadow.bias = -0.0005
    sun.shadow.normalBias = 0.02
    this.scene.add(sun)
    this.sun = sun
    const rim = new THREE.DirectionalLight(0xbfd4ff, 0.8)
    rim.position.set(8, 6, 10)
    this.scene.add(rim)
    for (let i = 0; i < 4; i++) {
      const l = new THREE.PointLight(0xffffff, 0, 8, 1.2)
      this.scene.add(l)
      this.lightPool.push(l)
    }
    // post
    this.composer = new EffectComposer(this.renderer)
    this.composer.setPixelRatio(1)
    this.composer.setSize(width, height)
    this.composer.addPass(new RenderPass(this.scene, this.camera))
    this.bloom = new UnrealBloomPass(new THREE.Vector2(width, height), bloom, 0.45, 1.25)
    this.composer.addPass(this.bloom)
    this.composer.addPass(new OutputPass())
  }

  setBackground(kind) {
    if (this.ground) { this.scene.remove(this.ground); this.ground = null }
    if (this.platform) { this.scene.remove(this.platform); this.platform = null }
    const grad = (top, bottom) => canvasTex(4, 256, (g, w, h) => {
      const lg = g.createLinearGradient(0, 0, 0, h)
      lg.addColorStop(0, top); lg.addColorStop(1, bottom)
      g.fillStyle = lg; g.fillRect(0, 0, w, h)
    })
    if (kind === 'hero') {
      this.scene.background = grad('#2b3140', '#11141b')
      return
    }
    this.scene.background = grad('#9fc3e6', '#e8eef3')
    this.scene.fog = new THREE.Fog(0xdfe7ee, 30, 70)
    // low-poly grass ground with a stone platform
    const g = new THREE.CircleGeometry(60, 9)
    g.rotateX(-Math.PI / 2)
    const ground = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ color: col([0.42, 0.62, 0.36]), roughness: 1, flatShading: true }))
    ground.receiveShadow = true
    this.scene.add(ground)
    this.ground = ground
    const pg = new THREE.CylinderGeometry(4.2, 4.6, 0.4, 8)
    const platform = new THREE.Mesh(pg, new THREE.MeshStandardMaterial({ color: col([0.62, 0.6, 0.56]), roughness: 0.9, flatShading: true }))
    platform.position.y = -0.2
    platform.receiveShadow = true
    this.scene.add(platform)
    this.platform = platform
    this.platformTop = 0
  }

  // offset everything so that a rig standing at y=0 sits on the platform
  setFrame(frame, dt) {
    const seen = new Set()
    for (const p of frame.parts) {
      seen.add(p.id)
      let entry = this.meshes.get(p.id)
      const key = `${p.class}|${p.shape}|${p.mat}|${p.color.join(',')}|${p.tr}|${p.face}`
      if (!entry || entry.key !== key) {
        if (entry) this.scene.remove(entry.mesh)
        if (p.tr >= 0.999) { this.meshes.set(p.id, { key, mesh: new THREE.Object3D() }); continue }
        let geo = GEO.box
        const meshGeo = p.meshName && MESHES[p.meshName]
        if (meshGeo) geo = meshGeo.geo
        else if (p.class === 'WedgePart') geo = GEO.wedge
        else if (p.class === 'CornerWedgePart') geo = GEO.corner
        else if (p.shape === 'Cylinder') geo = GEO.cyl
        else if (p.shape === 'Ball') geo = GEO.ball
        let mat = makeMaterial(p, this.env)
        if (p.face) {
          const faceMat = mat.clone()
          faceMat.map = TEX.face
          // blend the face over the skin color
          faceMat.onBeforeCompile = (sh) => {
            sh.fragmentShader = sh.fragmentShader.replace('#include <map_fragment>',
              'vec4 fc = texture2D(map, vMapUv); diffuseColor.rgb = mix(diffuseColor.rgb, fc.rgb, fc.a);')
          }
          faceMat.color = mat.color
          mat = [mat, mat, mat, mat, mat, faceMat]
        }
        const mesh = new THREE.Mesh(geo, mat)
        mesh.castShadow = p.mat !== 'Neon' && p.tr < 0.5
        mesh.receiveShadow = true
        mesh.matrixAutoUpdate = false
        this.scene.add(mesh)
        entry = { key, mesh }
        this.meshes.set(p.id, entry)
      }
      const m = cfMatrix(p.cf)
      let size = p.size
      if (p.shape === 'Ball' && p.class === 'Part') { const d = Math.min(...size); size = [d, d, d] }
      if (p.shape === 'Cylinder' && p.class === 'Part') { const d = Math.min(size[1], size[2]); size = [size[0], d, d] }
      const meshSrc = p.meshName && MESHES[p.meshName]
      if (meshSrc) size = size.map((v, i) => v / meshSrc.size[i])
      m.multiply(new THREE.Matrix4().makeScale(size[0], size[1], size[2]))
      entry.mesh.matrix.copy(m)
      if (entry.mesh.material && entry.mesh.material.map === TEX.wood) {
        // world-ish scale for grain
        TEX.wood.repeat.set(1, 1)
      }
    }
    for (const [id, e] of this.meshes) {
      if (!seen.has(id)) { this.scene.remove(e.mesh); this.meshes.delete(id) }
    }
    // lights
    this.lightPool.forEach((l, i) => {
      const L = frame.lights[i]
      if (!L) { l.intensity = 0; return }
      l.position.set(...L.pos)
      l.color = col(L.color)
      l.distance = L.range * 1.15
      l.intensity = L.b * 2.2
    })
    this.stepParticles(frame, dt)
    this.stepTrails(frame)
  }

  stepParticles(frame, dt) {
    const live = new Set()
    for (const e of frame.emitters) {
      live.add(e.id)
      let st = this.particles.get(e.id)
      if (!st) { st = { acc: 0, list: [] }; this.particles.set(e.id, st) }
      st.e = e
      const spawn = (n) => {
        const M = cfMatrix(e.cf)
        const rot = new THREE.Matrix4().extractRotation(M)
        for (let i = 0; i < n; i++) {
          // position: volume of the host part (Box) or the attachment point
          let lp = new THREE.Vector3()
          const hs = e.hostSize
          if (hs[0] + hs[1] + hs[2] > 0) {
            if (e.style === 'Surface') {
              const ax = Math.floor(rnd() * 3), sg = rnd() < 0.5 ? -1 : 1
              lp.set((rnd() - 0.5) * hs[0], (rnd() - 0.5) * hs[1], (rnd() - 0.5) * hs[2])
              lp.setComponent(ax, sg * hs[ax] / 2)
            } else lp.set((rnd() - 0.5) * hs[0], (rnd() - 0.5) * hs[1], (rnd() - 0.5) * hs[2])
          }
          const dirs = { Top: [0, 1, 0], Bottom: [0, -1, 0], Front: [0, 0, -1], Back: [0, 0, 1], Right: [1, 0, 0], Left: [-1, 0, 0] }
          let d = new THREE.Vector3(...(dirs[e.dir] || dirs.Top))
          const sx = THREE.MathUtils.degToRad(e.spread[0]) * (rnd() * 2 - 1)
          const sy = THREE.MathUtils.degToRad(e.spread[1]) * (rnd() * 2 - 1)
          // spread: rotate around the two axes perpendicular to the direction
          const perp1 = Math.abs(d.y) > 0.9 ? new THREE.Vector3(1, 0, 0) : new THREE.Vector3(0, 1, 0)
          const perp2 = new THREE.Vector3().crossVectors(d, perp1).normalize()
          d.applyAxisAngle(perp1, sx).applyAxisAngle(perp2, sy)
          const speed = rr(e.speed)
          const life = rr(e.life)
          const p = { local: lp.clone(), age: 0, life, rot: rr(e.rot), rotSpeed: rr(e.rotSpeed) }
          if (e.locked) {
            p.lvel = d.clone().multiplyScalar(speed)
          } else {
            p.pos = lp.clone().applyMatrix4(M)
            p.vel = d.clone().applyMatrix4(rot).multiplyScalar(speed)
          }
          st.list.push(p)
        }
      }
      if (e.enabled && e.rate > 0) {
        st.acc += e.rate * dt
        const n = Math.floor(st.acc)
        st.acc -= n
        spawn(n)
      }
      for (const em of frame.emits) if (em.id === e.id) { if (em.clear) st.list = []; else spawn(Math.round(em.n)) }
      // integrate
      const acc = new THREE.Vector3(...e.accel)
      const M = cfMatrix(e.cf)
      for (const p of st.list) {
        const sdt = dt * (e.timeScale || 1)
        p.age += sdt
        p.rot += p.rotSpeed * sdt
        const dragK = Math.pow(2, -e.drag * sdt)
        if (e.locked) {
          p.lvel.multiplyScalar(dragK)
          p.local.addScaledVector(p.lvel, sdt)
          p.pos = p.local.clone().applyMatrix4(M)
        } else {
          p.vel.addScaledVector(acc, sdt)
          p.vel.multiplyScalar(dragK)
          p.pos.addScaledVector(p.vel, sdt)
        }
      }
      st.list = st.list.filter((p) => p.age < p.life)
    }
    for (const [id, st] of this.particles) if (!live.has(id)) this.particles.delete(id)
    // draw as sprites
    let si = 0
    const need = () => {
      if (si >= this.sprites.length) {
        const s = new THREE.Sprite(new THREE.SpriteMaterial({ transparent: true, depthWrite: false, toneMapped: false }))
        this.scene.add(s)
        this.sprites.push(s)
      }
      return this.sprites[si++]
    }
    for (const st of this.particles.values()) {
      const e = st.e
      const tex = particleTex(e.tex)
      for (const p of st.list) {
        const t = p.age / p.life
        const s = need()
        s.visible = true
        const c = cseqAt(e.color, t)
        const bright = (e.bright || 1) * (1 + e.light * 0.9)
        s.material.color.setRGB(c[0] * bright, c[1] * bright, c[2] * bright, THREE.SRGBColorSpace)
        s.material.opacity = Math.max(0, 1 - seqAt(e.transp, t))
        s.material.map = tex
        s.material.blending = e.light > 0.3 ? THREE.AdditiveBlending : THREE.NormalBlending
        s.material.rotation = THREE.MathUtils.degToRad(p.rot)
        s.material.needsUpdate = true
        const size = Math.max(0.001, seqAt(e.size, t))
        s.scale.set(size, size, size)
        s.position.copy(p.pos)
      }
    }
    for (let i = si; i < this.sprites.length; i++) this.sprites[i].visible = false
  }

  stepTrails(frame) {
    for (const m of this.trailMeshes) { this.scene.remove(m); m.geometry.dispose() }
    this.trailMeshes = []
    const now = frame.t
    for (const tr of frame.trails) {
      let st = this.trails.get(tr.id)
      if (!st) { st = { pts: [] }; this.trails.set(tr.id, st) }
      if (tr.enabled) st.pts.push({ a0: tr.a0, a1: tr.a1, t: now })
      st.pts = st.pts.filter((p) => now - p.t <= tr.life)
      if (st.pts.length < 2) continue
      // subdivide with Catmull-Rom so fast swings stay smooth
      const pts = st.pts
      const sample = (arr, key, i, f) => {
        const p0 = arr[Math.max(0, i - 1)][key], p1 = arr[i][key], p2 = arr[Math.min(arr.length - 1, i + 1)][key], p3 = arr[Math.min(arr.length - 1, i + 2)][key]
        const out = []
        for (let k = 0; k < 3; k++) {
          const a = p0[k], b = p1[k], c = p2[k], d = p3[k]
          out.push(0.5 * ((2 * b) + (-a + c) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (-a + 3 * b - 3 * c + d) * f * f * f))
        }
        return out
      }
      const pos = [], colr = []
      const SUB = 4
      const total = (pts.length - 1) * SUB + 1
      let idx = 0
      for (let i = 0; i < pts.length - 1; i++) {
        for (let s = 0; s < SUB; s++) {
          const f = s / SUB
          const age = now - (pts[i].t + (pts[i + 1].t - pts[i].t) * f)
          const ta = Math.min(1, age / tr.life)
          const a0 = sample(pts, 'a0', i, f), a1 = sample(pts, 'a1', i, f)
          const w = seqAt(tr.width, ta)
          const mid = a0.map((v, k) => (v + a1[k]) / 2)
          const p0 = a0.map((v, k) => mid[k] + (v - mid[k]) * w)
          const p1 = a1.map((v, k) => mid[k] + (v - mid[k]) * w)
          const c = cseqAt(tr.color, ta)
          const al = Math.max(0, 1 - seqAt(tr.transp, ta))
          const k = 1 + tr.light * 0.8
          const cc = new THREE.Color().setRGB(c[0] * k, c[1] * k, c[2] * k, THREE.SRGBColorSpace)
          pos.push(...p0, ...p1)
          colr.push(cc.r, cc.g, cc.b, al, cc.r, cc.g, cc.b, al)
          idx++
        }
      }
      const last = pts[pts.length - 1]
      {
        const c = cseqAt(tr.color, 0), al = Math.max(0, 1 - seqAt(tr.transp, 0)), k = 1 + tr.light * 0.8
        const cc = new THREE.Color().setRGB(c[0] * k, c[1] * k, c[2] * k, THREE.SRGBColorSpace)
        const w = seqAt(tr.width, 0)
        const mid = last.a0.map((v, j) => (v + last.a1[j]) / 2)
        pos.push(...last.a0.map((v, j) => mid[j] + (v - mid[j]) * w), ...last.a1.map((v, j) => mid[j] + (v - mid[j]) * w))
        colr.push(cc.r, cc.g, cc.b, al, cc.r, cc.g, cc.b, al)
      }
      const n = pos.length / 6
      const index = []
      for (let i = 0; i < n - 1; i++) {
        const a = i * 2, b = i * 2 + 1, c = i * 2 + 2, d = i * 2 + 3
        index.push(a, b, c, b, d, c)
      }
      const g = new THREE.BufferGeometry()
      g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3))
      g.setAttribute('color', new THREE.Float32BufferAttribute(colr, 4))
      g.setIndex(index)
      const m = new THREE.Mesh(g, new THREE.MeshBasicMaterial({
        vertexColors: true, transparent: true, side: THREE.DoubleSide, depthWrite: false, toneMapped: false,
        blending: tr.light > 0.3 ? THREE.AdditiveBlending : THREE.NormalBlending,
      }))
      this.scene.add(m)
      this.trailMeshes.push(m)
    }
  }

  look(pos, target, fov) {
    this.camera.position.set(...pos)
    if (fov) { this.camera.fov = fov; this.camera.updateProjectionMatrix() }
    this.camera.lookAt(new THREE.Vector3(...target))
  }

  render() { this.composer.render() }
}

export { THREE }
