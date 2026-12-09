// Builds each result's standalone StoreUI.client.luau from _src/result-N.luau
// by inlining the kit at the `--#include LowPolyKit` line, then renders previews.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { execFileSync } from 'node:child_process'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
const here = dirname(fileURLToPath(import.meta.url))
const root = join(here, '..')
const kit = readFileSync(join(here, 'LowPolyKit.luau'), 'utf8')
const flags = process.argv.slice(2).filter((a) => a.startsWith('--'))
for (const n of process.argv.slice(2).filter((a) => !a.startsWith('--'))) {
  const src = readFileSync(join(root, '_src', `result-${n}.luau`), 'utf8')
  const out = join(root, `result-${n}`)
  mkdirSync(out, { recursive: true })
  const file = join(out, 'StoreUI.client.luau')
  writeFileSync(file, src.replace('--#include LowPolyKit', kit.trim()))
  execFileSync('node', [join(root, '..', '_emulator', 'run.mjs'), file, out, ...flags], { stdio: 'inherit' })
}
