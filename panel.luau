--!nonstrict

local types = require("./lib/types.luau")
local kdl = require("./lib/kdl.luau")
local shaders = require("./lib/shaders.luau")
local view = require("./lib/view.luau")

local DEFAULT_CONFIG = "~/.config/niri/config.kdl"

local CONFIG_PATH

do
  local raw = noctalia.getConfig("niri_config")

  if type(raw) ~= "string" or raw == "" then
    raw = DEFAULT_CONFIG
  end

  CONFIG_PATH = noctalia.expandPath(raw)
end

local NIRIFX_PATH = (string.match(CONFIG_PATH, "^(.*)/[^/]*$") or ".") .. "/nirifx.kdl"
local STATE_PATH = (noctalia.pluginDataDir() :: string) .. "/state.json"

local state: types.State = {
  shaders = {},
  selected = nil,
  duration = "250",
  curve = "ease-out-cubic",
  curves = { "ease-out-cubic", "ease-out-quad", "ease-out-expo", "linear" },
  status = "idle",
  errorMsg = nil,
  applied = nil,
}

local render: () -> ()
local handlers: types.Handlers

local function contains(t: { string }, v: string): boolean
  for _, x in ipairs(t) do
    if x == v then
      return true
    end
  end

  return false
end

local function loadApplied(): string?
  local raw = noctalia.readFile(STATE_PATH)

  if not raw then
    return nil
  end

  local decoded = noctalia.json.decode(raw)

  if type(decoded) ~= "table" or type(decoded.applied) ~= "string" then
    return nil
  end

  return decoded.applied
end

local function selectShader(name: string)
  state.selected = name
  local dur, crv = shaders.readConfig(name)
  state.duration = dur
  state.curve = crv

  if not contains(state.curves, crv) then
    table.insert(state.curves, crv)
  end

  state.errorMsg = nil
  render()
end

local function doFetch()
  if state.status == "cloning" then
    return
  end

  state.status = "cloning"
  state.errorMsg = nil
  render()

  shaders.fetch(function(err: string?)
    state.status = "idle"

    if err then
      state.errorMsg = err
      render()
      return
    end

    state.shaders = shaders.list()

    if #state.shaders == 0 then
      state.errorMsg = "Fetch finished but no shaders were found in the repo."
    end

    render()
  end)
end

local function doApply()
  if not state.selected then
    return
  end

  local dur = string.match(state.duration, "^%s*(%d+)%s*$")

  if not dur then
    state.errorMsg = "Duration must be a whole number of milliseconds."
    render()
    return
  end

  state.duration = dur
  state.status = "applying"
  state.errorMsg = nil
  render()

  local openGlsl, closeGlsl = shaders.glsl(state.selected)
  local ok, err = noctalia.writeFile(NIRIFX_PATH, kdl.buildAnimations(openGlsl, closeGlsl, dur, state.curve))

  if not ok then
    state.status = "idle"
    state.errorMsg = "Couldn't write nirifx.kdl: " .. tostring(err)
    render()
    return
  end

  local cfg = noctalia.readFile(CONFIG_PATH) or ""
  local iok, ierr = noctalia.writeFile(CONFIG_PATH, kdl.withInclude(cfg))

  if not iok then
    state.status = "idle"
    state.errorMsg = "Wrote nirifx.kdl but couldn't update config.kdl: " .. tostring(ierr)
    render()
    return
  end

  state.applied = state.selected
  noctalia.writeFile(STATE_PATH, (noctalia.json.encode({ applied = state.applied }) :: string))
  state.status = "idle"
  noctalia.notify("nirifx", "Applied " .. (state.applied :: string) .. " — open or close a window to see it.")

  render()
end

handlers = {
  select = selectShader,
  fetch = doFetch,
  apply = doApply,
  close = function()
    panel.close()
  end,
  setDuration = function(v: string)
    state.duration = v
  end,
  setCurve = function(v: string)
    local i = tonumber(v)

    if not i then
      render()
      return
    end

    state.curve = state.curves[i + 1] or state.curves[i] or state.curve
    render()
  end,
}

render = function()
  panel.render(view.build(state, handlers))
end

function onOpen(_context: string?)
  state.applied = loadApplied()
  state.shaders = shaders.list()

  if state.applied and contains(state.shaders, state.applied) then
    selectShader(state.applied)
    return
  end

  render()
end
