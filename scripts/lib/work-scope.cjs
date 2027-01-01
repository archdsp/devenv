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

function companyRoot(cwd, home) {
  const workspaces = workspacesRoot(home)
  const resolved = resolvePath(cwd, home)
  const prefix = workspaces + path.sep
  if (resolved !== workspaces && !resolved.startsWith(prefix)) return null
  if (resolved === workspaces) return null
  const company = resolved.slice(prefix.length).split(path.sep)[0]
  if (!companyName(company)) return null
  return path.join(workspaces, company)
}

function inCompany(cwd, home) {
  return Boolean(companyRoot(cwd, home))
}

function validCompanyPath(input, home) {
  const resolved = resolvePath(input, home)
  return companyRoot(resolved, home) ? resolved : null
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
  readConfiguredRoot,
  resolvePath,
  companyName
}
