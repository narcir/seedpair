// Inline the compiled CJS engine and the exact license notices for its core.
// The resulting file runs offline from file:// with no server or downloads.
const fs = require('node:fs')
const path = require('node:path')
const { homedir } = require('node:os')
const root = path.resolve(__dirname, '..')
const read = (...p) => fs.readFileSync(path.resolve(root, ...p), 'utf8')
const core = path.join(process.env.MOON_HOME || path.join(homedir(), '.moon'), 'lib', 'core')
const notices = [
  'SeedPair', read('LICENSE'), 'MoonBit core', read(core, 'LICENSE'), read(core, 'NOTICE')
].join('\n\n')
const htmlText = s => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;')
const js = read('_build/js/release/build/bridge/bridge.js')
if (!js.includes('exports.analyze') || /<\/script/i.test(js)) throw Error('Unexpected MoonBit build output')
const wrap = 'const analyze = (() => {\nconst exports = {};\n' + js + '\nreturn exports.analyze;\n})();'
const example = name => JSON.stringify(read('examples', name + '.csv')).replaceAll('<','\\u003c')
const result = read('web/app.html')
  .replace('/* ENGINE */', () => wrap)
  .replace('<!-- LICENSES -->', () => htmlText(notices))
  .replace(/\/\* EXAMPLE (\w+) \*\//g, (_, name) => example(name))
fs.mkdirSync(path.join(root, 'dist'), {recursive: true})
fs.writeFileSync(path.join(root, 'dist/SeedPair.html'), result)
console.log('Built dist/SeedPair.html')
