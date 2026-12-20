'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const os = require('node:os');
const home = os.homedir();
const config = path.join(home, '.config/devenv');
const rootFile = path.join(config, 'mcp-work-root');
const workFile = fs.existsSync(rootFile) ? rootFile : path.join(config, 'work-root');
const catalog = {
  github: 'https://api.githubcopilot.com/mcp/',
  atlassian: 'https://mcp.atlassian.com/v2/mcp',
  sentry: 'https://mcp.sentry.dev/mcp',
};
const apps = ['cursor', 'claude', 'chatgpt'];
let scope, base, registry, cursor, claude, auth;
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
      const backup = file + '.bak-' + path.basename(temp);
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

function workspace(dir) {
  const resolved = fs.realpathSync(path.resolve(dir.replace(/^~\//, home + '/')));
  if (!fs.statSync(resolved).isDirectory() || resolved === '/' || resolved === fs.realpathSync(home))
    fail('회사 전용 하위 폴더를 선택하세요.');
  return resolved;
}

function profile() {
  const root = fs.existsSync(workFile) ? workspace(fs.readFileSync(workFile, 'utf8').trim()) : null;
  const cwd = fs.realpathSync('.');
  scope = root && (cwd === root || cwd.startsWith(root + path.sep)) ? 'work' : 'personal';
  base = path.join(home, '.local/share/devenv/mcp', scope);
  registry = path.join(base, 'servers.json');
  cursor = path.join(base, '.cursor/mcp.json');
  claude = path.join(base, 'claude/.claude.json');
  auth = path.join(base, 'login.json');
  for (const dir of [base,path.dirname(cursor),path.dirname(claude),path.join(base,'browser'),path.join(base,'cursor-data')]) {
    if (fs.lstatSync(dir, {throwIfNoEntry:false})?.isSymbolicLink())
      fail('프로필 경로의 심볼릭 링크를 확인하세요: ' + dir);
  }
  return root;
}

function binary(...names) {
  return names.find(n => process.env.PATH.split(path.delimiter).some(dir => {
    if (!path.isAbsolute(dir)) return false;
    try { fs.accessSync(path.join(dir, n), fs.constants.X_OK); return true; }
    catch { return false; }
  }));
}

function client(app, args, launch = false) {
  const command = app === 'cursor' ? (launch ? 'cursor' : binary('cursor-agent', 'agent')) : 'claude';
  if (!command) fail('Cursor CLI가 필요합니다.');
  fs.mkdirSync(base, {recursive:true, mode:0o700});
  const env = {...process.env, HOME:base, CLAUDE_CONFIG_DIR:path.dirname(claude),
    XDG_CONFIG_HOME:path.join(base, '.config'), XDG_DATA_HOME:path.join(base, '.local/share'),
    XDG_CACHE_HOME:path.join(base, '.cache')};
  for (const key of ['ANTHROPIC_API_KEY','ANTHROPIC_AUTH_TOKEN','CLAUDE_CODE_OAUTH_TOKEN','CURSOR_API_KEY'])
    delete env[key];
  execFileSync(command, args, {env, cwd:launch ? process.cwd() : base, stdio:'inherit'});
}

function browser() {
  const url = 'https://chatgpt.com/#settings/Connectors';
  const chrome = process.platform === 'darwin'
    ? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
    : binary('google-chrome','chromium','chromium-browser');
  console.log(scope, '· ChatGPT 설정 → 앱 · 직접 계정 확인 및 승인:', url);
  if (!chrome || process.env.SSH_CONNECTION || (process.platform === 'darwin' && !fs.existsSync(chrome))) {
    console.log('브라우저에서 해당 프로필로 직접 열어주세요.');
    return;
  }
  fs.mkdirSync(base, {recursive:true, mode:0o700});
  const proc = require('node:child_process').spawn(chrome,
    ['--user-data-dir=' + path.join(base, 'browser'), '--no-first-run', url],
    {detached:true, stdio:'ignore'});
  proc.unref();
  proc.on('error', () => { console.error('브라우저 실행 실패 · 직접 연결하세요.'); process.exitCode = 1; });
}

function server(app, label) {
  const servers = read(app === 'cursor' ? cursor : claude).mcpServers ?? {};
  if (!object(servers)) fail(app + ' mcpServers 형식 오류');
  return own(servers, label) ? servers[label] : undefined;
}

function apply(label, url, app) {
  if (!apps.includes(app)) fail('대상: cursor | claude | chatgpt');
  if (app === 'chatgpt') {
    console.log('ChatGPT · 설정 → 앱에서 직접 연결 또는 해제:', label, url);
    if (action !== 'apply') browser();
    return;
  }
  const current = server(app, label);
  if (current !== undefined && (current?.url !== url || current?.command))
    fail(app + ' 동명 서버 유지: ' + label);
  const history = read(auth);
  const key = app + ':' + label;
  if (action === 'logout') {
    if (!current) fail('등록된 서버가 없습니다.');
    if (app === 'claude') client(app, ['mcp','logout',label]);
    else {
      const data = read(cursor);
      delete data.mcpServers[label];
      save(cursor, data);
      console.log('Cursor 등록만 제거했습니다. 공급자 설정에서 OAuth 권한을 해제하세요.');
    }
    delete history[key];
    save(auth, history);
    return;
  }
  if (!current) {
    if (app === 'cursor') {
      const data = read(cursor);
      data.mcpServers ??= {};
      data.mcpServers[label] = {url};
      save(cursor, data);
    } else client(app, ['mcp','add','--scope','user','--transport','http',label,url]);
  }
  console.log(scope, app, label, '등록 확인');
  if (action === 'login') {
    client(app, ['mcp','login',label]);
    history[key] = {url, time:new Date().toISOString()};
    save(auth, history);
  }
}

function status(data) {
  const history = read(auth);
  for (const [label, url] of Object.entries(data)) {
    const states = ['cursor','claude'].map(app => {
      const entry = server(app, label);
      const record = history[app + ':' + label];
      const last = record?.url === url && record.time;
      const state = !entry ? '미등록' : entry.url !== url || entry.command ? '충돌' :
        last ? '최근 로그인 ' + last : '등록';
      return app + ': ' + state;
    });
    console.log(label, ...states, 'chatgpt: 웹 확인');
  }
  console.log('등록 및 로그인 이력입니다. 현재 토큰 유효성은 앱에서 확인하세요.');
}

function main() {
  if (action === 'workspace' && name) {
    if (value) fail('jisu mcp workspace PATH');
    if (name === '--reset') fs.rmSync(rootFile, {force:true});
    else {
      const dir = workspace(name);
      if (dir.trim() !== dir || /[\r\n]/.test(dir)) fail('잘못된 경로');
      fs.mkdirSync(config, {recursive:true, mode:0o700});
      const temp = fs.mkdtempSync(rootFile + '.');
      fs.writeFileSync(path.join(temp, 'root'), dir + '\n', {mode:0o600});
      fs.renameSync(path.join(temp, 'root'), rootFile);
      fs.rmdirSync(temp);
    }
  }
  const root = profile();
  if (action === 'workspace') return console.log(scope, '· 회사 Workspace:', root || '미지정');
  if (action === 'catalog') {
    for (const [id,url] of Object.entries(catalog)) console.log(id, url);
    return;
  }
  const data = read(registry);
  const valid = id => /^[a-zA-Z0-9][a-zA-Z0-9_-]{0,63}$/.test(id || '');
  for (const [id,url] of Object.entries(data)) {
    if (!valid(id)) fail('잘못된 서버 이름');
    endpoint(url);
  }
  if (action === 'ids') return Object.keys(data).forEach(id => console.log(id));
  console.log('MCP ·', scope, '·', Object.keys(data).length, 'servers');
  if (action === 'list' && !name) {
    for (const [label,input] of Object.entries(data)) console.log(label, new URL(input).origin);
    return;
  }
  if (action === 'doctor') {
    console.log('서버 목록:', registry);
    for (const group of [['fzf'],['cursor'],['cursor-agent','agent'],['claude']])
      console.log(group[0], binary(...group) ? '설치됨' : '미설치');
    if (fs.existsSync(path.join(config,'mcp.json'))) console.log('이전 목록 발견: 개인 폴더에서 jisu mcp import');
    read(cursor); read(claude);
    return status(data);
  }
  if (action === 'status') return status(data);
  if (action === 'import') {
    if (scope !== 'personal') fail('개인 폴더에서만 가져올 수 있습니다.');
    for (const [id,url] of Object.entries(read(path.join(config,'mcp.json')))) {
      if (!valid(id) || (own(data,id) && data[id] !== url)) fail('이전 목록 이름 충돌');
      data[id] = endpoint(url);
    }
    return save(registry,data);
  }
  if (action === 'launch' && apps.includes(name)) {
    if (name === 'chatgpt') return browser();
    return client(name, name === 'cursor' ? ['--user-data-dir',path.join(base,'cursor-data'),process.cwd()] : [], true);
  }
  if (action === 'sync' && !name) {
    if (!Object.keys(data).length) fail('먼저 서버를 추가하세요.');
    for (const [id,url] of Object.entries(data)) {
      for (const app of apps) {
        try { apply(id,url,app); }
        catch (err) {
          console.error(id, app, err.code === 'ENOENT' ? 'CLI 미설치' : err.message);
          process.exitCode = 1;
        }
      }
    }
    return;
  }
  if (extra.length || !valid(name)) fail('jisu mcp --help');
  if (action === 'add') {
    if (own(data,name)) fail('이미 등록된 이름입니다.');
    data[name] = endpoint(value || (own(catalog,name) && catalog[name]));
    save(registry,data);
    return console.log('목록에 저장:', name);
  }
  if (!own(data,name)) fail('목록에 없는 서버입니다.');
  if (['apply','login','logout'].includes(action)) return apply(name,data[name],value);
  if (action === 'remove' && !value) {
    const history = read(auth);
    for (const app of apps) delete history[app + ':' + name];
    save(auth,history);
    delete data[name];
    save(registry,data);
    return console.log('목록에서만 삭제했습니다. 앱 연결과 권한은 각 앱에서 해제하세요.');
  }
  fail('jisu mcp --help');
}
try { main(); } catch (error) {
  console.error(error.code === 'ENOENT' ? '실행 파일이나 설정 경로를 확인하세요.' : error.message);
  process.exitCode = 1;
}
