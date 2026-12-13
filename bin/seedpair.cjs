#!/usr/bin/env node
'use strict'
const { parseArgs } = require('node:util')
const { readFileSync } = require('node:fs')

const usage = [
  'Usage: node bin/seedpair.cjs BASE.csv CAND.csv [options]',
  '  --keys dataset,seed   Key columns, in order (default seed)',
  '  --metric score        Numeric column (default score)',
  '  --lower               Smaller values are better',
  '  --intersection        Allow a summary on common runs only',
  '  --json                Write the full report to stdout',
  '  --help                Print this message',
  'Exit codes: 0 summarized, 1 invalid input, 2 blocked by unmatched keys.'
].join('\n')

function read(path) {
  return new TextDecoder('utf-8', { fatal: true }).decode(readFileSync(path))
}
function run() {
  const { values, positionals } = parseArgs({
    allowPositionals: true,
    options: {
      keys: { type: 'string', default: 'seed' },
      metric: { type: 'string', default: 'score' },
      lower: { type: 'boolean', default: false },
      intersection: { type: 'boolean', default: false },
      json: { type: 'boolean' },
      help: { type: 'boolean', short: 'h' }
    }
  })
  if (values.help) { console.log(usage); return 0 }
  if (positionals.length !== 2) throw new Error(usage)
  const { analyze } = require('../_build/js/release/build/bridge/bridge.js')
  const result = analyze(read(positionals[0]), read(positionals[1]), values.keys,
    values.metric, values.lower, values.intersection)
  const data = JSON.parse(result)
  if (data.error) throw new Error(data.error)
  if (values.json) {
    console.log(result)
  } else {
    const { summary: s, pairs, baseline_only: a, candidate_only: b } = data
    console.log('Paired runs:', pairs.length, '|', values.lower ? 'lower is better' : 'higher is better')
    if (a.length) console.log('Only in baseline:', JSON.stringify(a))
    if (b.length) console.log('Only in candidate:', JSON.stringify(b))
    if (!s) {
      console.log(pairs.length ? 'Blocked. Inspect missing keys before using --intersection.' : 'Blocked. No matching keys.')
      return 2
    }
    if (a.length || b.length) console.log('Partial result. Unmatched runs excluded.')
    console.log('Mean gain:', s.mean, '| Median gain:', s.median)
    console.log('Wins / ties / losses:', [s.wins, s.ties, s.losses].join(' / '))
    console.log('Two-sided sign test p:', s.sign_p ?? 'not calculated')
    for (const g of data.groups) console.log('Group', JSON.stringify(g.name), 'n =', g.count, '| Mean gain:', g.mean)
    if (data.macro_mean !== null) console.log('Equal-group mean gain:', data.macro_mean)
  }
  return data.summary ? 0 : 2
}
try {
  process.exitCode = run()
} catch (error) {
  console.error(error.code === 'MODULE_NOT_FOUND'
    ? 'Build the engine first with moon build --target js --release'
    : error.message.replace(/[\x00-\x09\x0b-\x1f\x7f]/g, ' '))
  process.exitCode = 1
}
