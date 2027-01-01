const fs = require('node:fs')
const path = require('node:path')
const home = process.env.HOME
const mac = process.platform === 'darwin'
process.umask(0o077)

const KEY = 'remote.SSH.enableGPGAgentForwarding'
const rel = mac
  ? 'Library/Application Support/Cursor/User/settings.json'
  : '.config/Cursor/User/settings.json'
const file = path.join(home, rel)
const dir = path.dirname(file)
const root = path.join(__dirname, '../..')
const template = path.join(root, 'devenv/cursor/settings.json')

function parse(text) {
  const clean = text.replace(/\/\*[\s\S]*?\*\//g, '').replace(/^\s*\/\/.*$/gm, '')
  return JSON.parse(clean)
}

function desired() {
  const config = parse(fs.readFileSync(template, 'utf8'))
  if (config[KEY] !== true) throw Error('Cursor GPG 포워딩 템플릿이 올바르지 않습니다.')
  return true
}

function merge(text) {
  desired()
  if (!text.trim()) return JSON.stringify({ [KEY]: true }, null, 4) + '\n'
  const config = parse(text)
  if (!config || Array.isArray(config) || typeof config !== 'object') throw Error('invalid')
  if (Object.prototype.hasOwnProperty.call(config, KEY)) return text
  const end = text.lastIndexOf('}')
  if (end < 0) throw Error('invalid')
  let body = text.slice(0, end).replace(/\s*$/, '')
  if (!body.endsWith('{') && !body.endsWith(',')) body += ','
  return body + '\n    "' + KEY + '": true\n' + text.slice(end)
}

if (!fs.existsSync(dir) && !fs.existsSync(file)) process.exit(0)

const stat = fs.lstatSync(file, { throwIfNoEntry: false })
if (stat && !stat.isFile()) {
  console.error('기존 링크/특수 파일 유지:', rel)
  process.exit(0)
}

desired()
const old = stat ? fs.readFileSync(file, 'utf8') : ''
let next
try {
  next = merge(old)
} catch {
  console.error('Cursor 사용자 설정 유지:', file)
  process.exit(0)
}
if (old === next) process.exit(0)

fs.mkdirSync(dir, { recursive: true })
if (stat) {
  const base = path.join(home, '.local/share/devenv/backups')
  fs.mkdirSync(base, { recursive: true })
  const backup = fs.mkdtempSync(path.join(base, 'cursor-'))
  fs.copyFileSync(file, path.join(backup, 'settings.json'))
  console.error('Cursor 설정 백업:', backup)
}
const tmp = file + '.jisu-' + process.pid
fs.writeFileSync(tmp, next, { flag: 'wx' })
fs.renameSync(tmp, file)
