// Run after moon build --target js --release
const assert = require('node:assert/strict')
const {readFileSync} = require('node:fs')
const {join} = require('node:path')
const {analyze} = require('../_build/js/release/build/bridge/bridge.js')
const read = name => readFileSync(join(__dirname, '../examples', name + '.csv'), 'utf8')
const compare = (name, partial = false) => JSON.parse(analyze(
  read('baseline'), read(name), 'dataset, seed', 'score', false, partial
))
const complete = compare('candidate')
assert.deepEqual(complete.config, {
  keys: ['dataset','seed'], metric: 'score', lower: false, intersection: false
})
assert.deepEqual(complete.summary, {
  mean: 1, median: 1, wins: 4, ties: 1, losses: 1, sign_p: 0.375
})
assert.equal(complete.macro_mean, 1)
assert.deepEqual(complete.pairs.map(p => p.delta), [2,1,3,1,0,-1])
const blocked = compare('incomplete')
assert.equal(blocked.summary, null)
assert.equal(blocked.macro_mean, null)
assert.deepEqual(blocked.baseline_only, [['B','01']])
assert.deepEqual(blocked.candidate_only, [['B','04']])
assert.equal(compare('incomplete',true).summary.mean, 1)
assert.equal(compare('baseline').summary.sign_p, null)
assert.match(JSON.parse(analyze('','', 'k','v', false, false)).error, /^baseline:/)
console.log('Bridge contract OK')
