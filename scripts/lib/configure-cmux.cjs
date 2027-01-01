const fs = require('node:fs')
const path = require('node:path')
const home = process.env.HOME
const mac = process.platform === 'darwin'
process.umask(0o077)
let backup

function edit(rel, change) {
  const file = path.join(home, rel)
  const stat = fs.lstatSync(file, { throwIfNoEntry: false })
  if (stat && !stat.isFile()) return console.error('기존 링크/특수 파일 유지:', rel)
  const old = stat ? fs.readFileSync(file, 'utf8') : ''
  const next = change(old)
  if (old === next) return
  fs.mkdirSync(path.dirname(file), { recursive: true })
  if (stat) {
    const base = path.join(home, '.local/share/devenv/backups')
    fs.mkdirSync(base, { recursive: true })
    backup ||= fs.mkdtempSync(path.join(base, 'cmux-'))
    fs.copyFileSync(file, path.join(backup, path.basename(file)))
  }
  const tmp = file + '.jisu-' + process.pid
  fs.writeFileSync(tmp, next, { flag: 'wx' })
  fs.renameSync(tmp, file)
}

const commands = [
  { name: 'Grok TUI', command: 'grok' },
  { name: 'Grok Build', command: 'open -a "Grok Build" .' },
  { name: 'Grok Bot', command: 'open -a "Grok Bot"' },
  { name: 'Grok Login', command: 'grok login' },
  { name: 'Cursor Origin', command: 'jisu origin --tui' },
  { name: 'Origin PR', command: 'jisu origin pr list' }
]

function configure(text) {
  if (!text.trim()) return JSON.stringify({ schemaVersion: 1, commands }, null, 2) + '\n'
  // Keep the generated JSONC template intact. Never rewrite custom command arrays.
  try {
    const clean = text.replace(/^\s*\/\/.*$/gm, '').trim()
    const config = JSON.parse(clean.replace(/,\s*}$/, '}'))
    if (!config || Array.isArray(config) || typeof config !== 'object') throw Error()
    if (config.commands !== undefined) {
      if (Array.isArray(config.commands) && config.commands.length === 4 &&
          config.commands.every((x,i) => JSON.stringify(x) === JSON.stringify(commands[i])) && !text.includes('//')) {
        return JSON.stringify({ ...config, commands }, null, 2) + '\n'
      }
      if (!commands.every(c => config.commands.some(x => x.name === c.name))) {
        console.error('기존 cmux commands 유지: ~/.config/devenv/cmux-commands.json 참고')
      }
      return text
    }
    const pos = text.indexOf('{')
    if (pos !== text.search(/\S/)) throw Error()
    const comma = Object.keys(config).length ? ',' : ''
    return text.slice(0, pos + 1) + '\n  "commands": ' + JSON.stringify(commands, null, 2).replace(/\n/g, '\n  ') + comma + text.slice(pos + 1)
  } catch {
    console.error('cmux 사용자 설정 유지: ~/.config/devenv/cmux-commands.json 참고')
    return text
  }
}

if (mac) {
  edit('.config/devenv/cmux-commands.json', () => JSON.stringify({ commands }, null, 2) + '\n')
  edit('.config/cmux/cmux.json', configure)
  const legacy = path.join(home, 'Library/Application Support/com.mitchellh.ghostty/config')
  if (!fs.existsSync(legacy)) {
    edit('.config/ghostty/config', old => old || [
      ...(fs.existsSync(path.join(home, 'Library/Fonts/D2KodingLigatureNerdFontMono-Regular.ttf'))
        ? ['font-family = D2KodingLigature Nerd Font Mono'] : []),
      'font-size = 14', 'macos-option-as-alt = true', 'cursor-style-blink = true',
      'scrollback-limit = 10000000', 'clipboard-paste-protection = true', ''
    ].join('\n'))
  }
  const cli = '/Applications/cmux.app/Contents/Resources/bin/cmux'
  const link = path.join(home, '.local/bin/cmux')
  if (fs.existsSync(cli) && !fs.lstatSync(link, { throwIfNoEntry: false })) {
    fs.mkdirSync(path.dirname(link), { recursive: true })
    fs.symlinkSync(cli, link)
  }
}
if (fs.existsSync(path.join(home, '.grok')) || process.argv.includes('--grok')) {
  edit('.grok/config.toml', old => {
    // Only extend a fresh file or the installer's CLI-only configuration.
    if (old.trim() && !old.split('\n').every(line =>
      /^\s*(?:#.*|\[cli(?:\.channels\.[\w-]+)?\]|(?:channel|installer|binary|sources)\s*=\s*.+|\{\s*url\s*=.*\},?|\])?\s*$/.test(line))) return old
    return old + (old ? '\n' : '') + '[ui]\ntool_call_density = "compact-grouped"\npage_flip_on_send = false\n'
  })
}
if (backup) console.error('cmux/Grok 백업:', backup)
