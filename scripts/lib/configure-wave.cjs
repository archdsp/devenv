// Merge only managed options; never print API keys or copy them into source files.
const fs = require('fs');
const path = require('path');
const root = process.argv[2];
const home = process.env.HOME;
const parser = require(path.join(home, '.local/share/devenv/node/node_modules/jsonc-parser'));
const dir = path.join(home, '.config/waveterm');
fs.mkdirSync(dir, {recursive:true, mode:0o700});
const stamp = new Date().toISOString().replace(/[:.]/g,'-');
function read(file) {
  if (!fs.existsSync(file)) return {};
  const errors = [];
  const obj = parser.parse(fs.readFileSync(file,'utf8'), errors, {allowTrailingComma:true});
  if (errors.length || !obj || Array.isArray(obj) || typeof obj !== 'object') throw new Error('Invalid JSONC: '+file);
  return obj;
}
function write(file, obj) {
  if (fs.existsSync(file)) {
    const backup = file+'.before-devenv-'+stamp;
    fs.copyFileSync(file,backup); fs.chmodSync(backup,0o600);
  }
  const temp=file+'.tmp';
  fs.writeFileSync(temp,JSON.stringify(obj,null,2)+'\n',{mode:0o600});
  fs.chmodSync(temp,0o600); fs.renameSync(temp,file);
}
const settingsFile = path.join(dir,'settings.json');
const settings = {...read(settingsFile), ...read(path.join(root,'devenv/wave/settings.json'))};
settings['term:localshellpath'] = process.platform === 'darwin' ? '/bin/zsh' : '/bin/bash';
settings['term:localshellopts'] = ['-l'];
const aiFile=path.join(dir,'waveai.json');
const modes=read(aiFile);
const existing=Object.values(modes).find(m => m && m['ai:provider']==='openai' && m['ai:apitoken']);
for (const mode of Object.values(modes)) {
  if(mode?.['ai:provider']==='openai' && mode['ai:apitype']==='openai-responses' &&
     mode['ai:endpoint']==='https://api.openai.com/v1/chat/completions') {
    mode['ai:endpoint']='https://api.openai.com/v1/responses';
  }
}
for(const [id,mode] of Object.entries(read(path.join(root,'devenv/wave/waveai.json')))) {
  // Preserve local credentials on subsequent installs; reuse existing OpenAI credentials initially.
  const credentials=modes[id] || existing;
  if(credentials?.['ai:apitoken']) mode['ai:apitoken']=credentials['ai:apitoken'];
  if(credentials?.['ai:apitokensecretname']) mode['ai:apitokensecretname']=credentials['ai:apitokensecretname'];
  modes[id]=mode;
}
write(settingsFile,settings); write(aiFile,modes);
console.log('Wave settings merged: Option=Meta, font, shell and Responses API modes. Secrets not printed.');
