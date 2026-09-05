--!nonstrict

local DEFAULT_REPO = "https://github.com/nazar-gavrylyk/niri-shaders.git"

local M = {}
M.dir = (noctalia.pluginDataDir() :: string) .. "/repo"

local function repoUrl()
  local url = noctalia.getConfig("shaders_repo")

  if type(url) == "string" and url ~= "" then
    return url
  end

  return DEFAULT_REPO
end

function M.list()
  if not noctalia.fileExists(M.dir) then
    return {}
  end

  local names = noctalia.listDir(M.dir) or {}
  local out = {}

  for _, name in ipairs(names) do
    if name ~= ".git" and noctalia.fileExists(M.dir .. "/" .. name .. "/open.glsl") then
      table.insert(out, name)
    end
  end

  table.sort(out)

  return out
end

function M.readConfig(name)
  local raw = noctalia.readFile(M.dir .. "/" .. name .. "/config") or ""
  local dur = string.match(raw, 'duration%-ms%s+"?(%d+)"?')
  local crv = string.match(raw, 'curve%s+"?([%w%-]+)"?')

  return dur or "250", crv or "ease-out-cubic"
end

function M.glsl(name)
  local open = noctalia.readFile(M.dir .. "/" .. name .. "/open.glsl") or ""
  local close = noctalia.readFile(M.dir .. "/" .. name .. "/close.glsl") or ""

  return open, close
end

function M.fetch(onDone)
  local argv

  if noctalia.fileExists(M.dir .. "/.git") then
    argv = { "git", "-C", M.dir, "pull", "--ff-only" }
  else
    argv = { "git", "clone", "--depth", "1", repoUrl(), M.dir }
  end

  local started = noctalia.runAsync(argv, function(result)
    if result and result.exitCode == 0 then
      onDone(nil)
      return
    end

    local err = result and result.stderr or ""
    onDone("git failed: " .. noctalia.string.trim(err))
  end)

  if not started then
    onDone("Couldn't start git — is it installed and on PATH?")
  end
end

return M
