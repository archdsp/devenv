'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const os = require('node:os');
const home = os.homedir();
const registry = path.join(home, '.config/devenv/mcp.json');
const cursor = path.join(home, '.cursor/mcp.json');
const [action = 'list', name, value, ...extra] = process.argv.slice(2);
const own = (obj, key) => Object.prototype.hasOwnProperty.call(obj, key);
const object = x => x && typeof x === 'object' && !Array.isArray(x);
const fail = message => { throw new Error(message); };

function read(file) {
  const stat = fs.lstatSync(file, { throwIfNoEntry: false });
  if (!stat) return {};
  if (!stat.isFile()) fail('일반 파일만 지원: ' + file);
  try {
    const data = JSON.parse(fs.readFileSync(file, 'utf8'));
    if (object(data)) return data;
  } catch { /* Do not log potentially sensitive JSON. */ }
  fail('JSON 설정 확인 필요: ' + file);
}

function save(file, data) {
  fs.mkdirSync(path.dirname(file), { recursive: true, mode: 0o700 });
  const temp = fs.mkdtempSync(file + '.tmp-');
  try {
    const next = path.join(temp, 'next');
    fs.writeFileSync(next, JSON.stringify(data, null, 2) + '\n', { mode: 0o600 });
    if (fs.existsSync(file)) {
      const backup = file + '.bak-' + Date.now();
      fs.writeFileSync(backup, fs.readFileSync(file), { flag: 'wx', mode: 0o600 });
      console.log('백업:', backup);
    }
    fs.renameSync(next, file);
  } finally {
    fs.rmSync(temp, { recursive: true, force: true });
  }
}

function endpoint(input) {
  let url;
  try { url = new URL(input); } catch { fail('HTTPS URL이 필요합니다.'); }
  if (url.protocol !== 'https:' || url.username || url.password || url.search || url.hash)
    fail('계정·토큰·쿼리 없는 HTTPS URL만 지원합니다.');
  return url.href;
}

function login(label, target) {
  // Avoid project-local servers shadowing the user-level registration.
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'jisu-login-'));
  try {
    const args = ['mcp', 'login', label];
    const opts = { cwd, stdio: 'inherit' };
    if (target === 'claude') return execFileSync('claude', args, opts);
    try { execFileSync('cursor-agent', args, opts); }
    catch (err) {
      if (err.code !== 'ENOENT') throw err;
      execFileSync('agent', args, opts);
    }
  } finally { fs.rmSync(cwd, { recursive: true, force: true }); }
}

function apply(label, url, target) {
  if (target === 'cursor') {
    const config = read(cursor);
    if (!own(config, 'mcpServers')) config.mcpServers = {};
    const servers = config.mcpServers;
    if (!object(servers)) fail('Cursor mcpServers 형식 오류');
    if (own(servers, label)) {
      if (servers[label]?.url !== url) fail('Cursor 동명 서버 유지: ' + label);
      console.log('Cursor 이미 등록:', label);
    } else {
      servers[label] = { url };
      save(cursor, config);
      console.log('Cursor 등록:', label);
    }
  } else if (target === 'claude') {
    const file = process.env.CLAUDE_CONFIG_DIR
      ? path.join(process.env.CLAUDE_CONFIG_DIR, '.claude.json') : path.join(home, '.claude.json');
    const servers = read(file).mcpServers || {};
    if (own(servers, label)) {
      if (servers[label]?.url !== url) fail('Claude 동명 서버 유지: ' + label);
    } else {
      execFileSync('claude', ['mcp', 'add', '--scope', 'user', '--transport', 'http', label, url],
        { stdio: 'inherit' });
    }
  } else if (target === 'chatgpt') {
    console.log('ChatGPT 설정 → 앱 → MCP 앱 만들기 → OAuth 연결 승인:', label, url);
    const page = 'https://chatgpt.com/#settings/Connectors';
    console.log('브라우저에서 직접 완료하세요:', page);
    if (action === 'login' && !process.env.SSH_CONNECTION)
      execFileSync(process.platform === 'darwin' ? 'open' : 'xdg-open', [page], { stdio: 'inherit' });
    return;
  } else fail('대상: cursor | claude | chatgpt');
  if (action === 'login') login(label, target);
}

function main() {
  const data = read(registry);
  if (action === 'list' && !name) {
    if (!Object.keys(data).length) console.log('서버 없음 · jisu mcp add --help');
    for (const [label, input] of Object.entries(data))
      console.log(label, new URL(endpoint(input)).origin);
    return;
  }
  if (extra.length || !/^[a-zA-Z0-9][a-zA-Z0-9_-]{0,63}$/.test(name || ''))
    fail('jisu mcp --help');
  if (action === 'add' && value) {
    if (own(data, name)) fail('이미 등록된 이름입니다.');
    data[name] = endpoint(value);
    save(registry, data);
    return console.log('목록에 저장:', name, '· jisu mcp apply', name, 'cursor');
  }
  if (!own(data, name)) fail('목록에 없는 서버입니다.');
  if (action === 'apply' || action === 'login') return apply(name, endpoint(data[name]), value);
  if (action === 'remove' && !value) {
    delete data[name];
    save(registry, data);
    return console.log('목록에서만 삭제했습니다. 앱 연결과 권한은 각 앱에서 해제하세요.');
  }
  fail('jisu mcp --help');
}
try { main(); } catch (error) {
  console.error(error.code === 'ENOENT' ? '실행 파일이나 설정 경로를 확인하세요.' : error.message);
  process.exitCode = 1;
}
