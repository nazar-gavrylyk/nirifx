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
  mode = "both",
  openDur = "250",
  openCurve = "ease-out-cubic",
  closeDur = "250",
  closeCurve = "ease-out-cubic",
  curves = { "ease-out-cubic", "ease-out-quad", "ease-out-expo", "linear" },
  status = "idle",
  errorMsg = nil,
  applied = {},
  favorites = {},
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

local function rememberCurve(crv: string)
  if not contains(state.curves, crv) then
    table.insert(state.curves, crv)
  end
end

local function loadState(): ({ open: types.Slot?, close: types.Slot? }, { [string]: boolean? })
  local raw = noctalia.readFile(STATE_PATH)

  if not raw then
    return {}, {}
  end

  local decoded = noctalia.json.decode(raw)

  if type(decoded) ~= "table" then
    return {}, {}
  end

  local function slot(x): types.Slot?
    if type(x) ~= "table" or type(x.shader) ~= "string" then
      return nil
    end

    return {
      shader = x.shader,
      duration = tostring(x.duration or "250"),
      curve = tostring(x.curve or "ease-out-cubic"),
    }
  end

  local applied = { open = nil, close = nil }

  if type(decoded.applied) == "table" then
    applied = { open = slot(decoded.applied.open), close = slot(decoded.applied.close) }
  end

  local favorites: { [string]: boolean? } = {}

  if type(decoded.favorites) == "table" then
    for name, v in pairs(decoded.favorites) do
      if v == true and type(name) == "string" then
        favorites[name] = true
      end
    end
  end

  return applied, favorites
end

local function appliedSlots(name: string): (boolean, boolean)
  local o = state.applied.open ~= nil and state.applied.open.shader == name
  local c = state.applied.close ~= nil and state.applied.close.shader == name

  return o, c
end

local function selectShader(name: string)
  state.selected = name

  local cfgDur, cfgCrv = shaders.readConfig(name)
  local onOpen, onClose = appliedSlots(name)

  if onOpen then
    local slot = state.applied.open :: types.Slot
    state.openDur, state.openCurve = slot.duration, slot.curve
  else
    state.openDur, state.openCurve = cfgDur, cfgCrv
  end

  if onClose then
    local slot = state.applied.close :: types.Slot
    state.closeDur, state.closeCurve = slot.duration, slot.curve
  else
    state.closeDur, state.closeCurve = cfgDur, cfgCrv
  end

  rememberCurve(state.openCurve)
  rememberCurve(state.closeCurve)

  if onOpen and onClose then
    state.mode = "both"
  elseif onOpen then
    state.mode = "open"
  elseif onClose then
    state.mode = "close"
  else
    state.mode = "both"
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

local function parseDur(v: string): string?
  return string.match(v, "^%s*(%d+)%s*$")
end

local function slotSpec(slot: types.Slot?, which: string)
  if not slot then
    return nil
  end

  local open, close = shaders.glsl(slot.shader)

  return {
    glsl = (which == "open") and open or close,
    duration = slot.duration,
    curve = slot.curve,
  }
end

local function saveStateFile()
  noctalia.writeFile(STATE_PATH, (noctalia.json.encode({ applied = state.applied, favorites = state.favorites }) :: string))
end

local function writeApplied()
  state.status = "applying"
  state.errorMsg = nil
  render()

  local body = kdl.buildAnimations(slotSpec(state.applied.open, "open"), slotSpec(state.applied.close, "close"))
  local ok, err = noctalia.writeFile(NIRIFX_PATH, body)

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

  saveStateFile()
  state.status = "idle"
  noctalia.notify("nirifx", "Applied — open or close a window to see it.")

  render()
end

local function doApply()
  if not state.selected then
    return
  end

  local wantOpen = state.mode ~= "close"
  local wantClose = state.mode ~= "open"

  local od, cd

  if wantOpen then
    od = parseDur(state.openDur)

    if not od then
      state.errorMsg = "Open duration must be a whole number of milliseconds."
      render()
      return
    end
  end

  if wantClose then
    cd = parseDur(state.closeDur)

    if not cd then
      state.errorMsg = "Close duration must be a whole number of milliseconds."
      render()
      return
    end
  end

  if wantOpen then
    state.openDur = od
    state.applied.open = { shader = state.selected, duration = od, curve = state.openCurve }
  end

  if wantClose then
    state.closeDur = cd
    state.applied.close = { shader = state.selected, duration = cd, curve = state.closeCurve }
  end

  writeApplied()
end

local function toggleFavorite(name: string)
  state.favorites[name] = not state.favorites[name] or nil
  saveStateFile()
  render()
end

function onFavContextActivate(actionId: string, context: string?)
  if actionId == "toggle-fav" and type(context) == "string" then
    toggleFavorite(context)
  end
end

local function doClear()
  if not state.selected then
    return
  end

  local onOpen, onClose = appliedSlots(state.selected)

  if state.mode ~= "close" and onOpen then
    state.applied.open = nil
  end

  if state.mode ~= "open" and onClose then
    state.applied.close = nil
  end

  writeApplied()
end

handlers = {
  select = selectShader,
  fetch = doFetch,
  apply = doApply,
  clear = doClear,
  close = function()
    panel.close()
  end,
  setMode = function(m: string)
    state.mode = m :: types.Mode
    render()
  end,
  setOpenDur = function(v: string)
    state.openDur = v
  end,
  setCloseDur = function(v: string)
    state.closeDur = v
  end,
  setOpenCurve = function(_index: string, text: string)
    if text ~= "" then
      state.openCurve = text
      render()
    end
  end,
  setCloseCurve = function(_index: string, text: string)
    if text ~= "" then
      state.closeCurve = text
      render()
    end
  end,
  toggleFavorite = toggleFavorite,
}

render = function()
  panel.render(view.build(state, handlers))
end

function onOpen(_context: string?)
  state.applied, state.favorites = loadState()
  state.shaders = shaders.list()

  local pick = (state.applied.open and state.applied.open.shader)
    or (state.applied.close and state.applied.close.shader)

  if pick and contains(state.shaders, pick) then
    selectShader(pick)
    return
  end

  render()
end
