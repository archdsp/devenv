'use strict'
const fs = require('node:fs')
const path = require('node:path')

function realHome(home) {
  try { return fs.realpathSync(home) } catch { return path.resolve(home) }
}

function workspacesRoot(home) {
  return path.join(realHome(home), 'Workspaces')
}

function companyName(name) {
  return Boolean(name) && name !== '.' && name !== '..' && !name.startsWith('.') && !/[\\/]/.test(name)
}

function resolvePath(input, home) {
  const expanded = String(input || '').replace(/^~\//, realHome(home) + '/')
  try { return fs.realpathSync(expanded) } catch { return path.resolve(expanded) }
}

function legacyCompanyRoot(cwd, home) {
  const workspaces = workspacesRoot(home)
  const resolved = resolvePath(cwd, home)
  const prefix = workspaces + path.sep
  if (resolved !== workspaces && !resolved.startsWith(prefix)) return null
  if (resolved === workspaces) return null
  const company = resolved.slice(prefix.length).split(path.sep)[0]
  if (!companyName(company)) return null
  return path.join(workspaces, company)
}

function configuredWorkRoot(home) {
  const workspaces = workspacesRoot(home)
  const file = path.join(realHome(home), '.config/devenv/work-root')
  try {
    const value = fs.readFileSync(file, 'utf8').split(/\r?\n/, 1)[0].trim().replace(/\/$/, '')
    if (value) {
      const resolved = resolvePath(value, home)
      if (resolved === workspaces) return workspaces
      if (legacyCompanyRoot(resolved, home)) return resolved
    }
  } catch { /* Missing or unreadable work-root keeps the default. */ }
  return workspaces
}

function companyRoot(cwd, home) {
  const resolved = resolvePath(cwd, home)
  const configured = configuredWorkRoot(home)
  const workspaces = workspacesRoot(home)
  if (configured === workspaces) return legacyCompanyRoot(resolved, home)
  if (resolved === configured || resolved.startsWith(configured + path.sep)) return configured
  return null
}

function inCompany(cwd, home) {
  return Boolean(companyRoot(cwd, home))
}

function validCompanyPath(input, home) {
  const resolved = resolvePath(input, home)
  return companyRoot(resolved, home) ? resolved : null
}

function setupCompanyPath(input, home) {
  const resolved = resolvePath(input, home)
  if (resolved === workspacesRoot(home)) return resolved
  return legacyCompanyRoot(resolved, home) ? resolved : null
}

function readConfiguredRoot(file, home) {
  if (!file || !fs.existsSync(file)) return null
  const value = fs.readFileSync(file, 'utf8').trim()
  return value ? validCompanyPath(value, home) : null
}

module.exports = {
  workspacesRoot,
  companyRoot,
  inCompany,
  validCompanyPath,
  setupCompanyPath,
  readConfiguredRoot,
  resolvePath,
  companyName,
  configuredWorkRoot
}
