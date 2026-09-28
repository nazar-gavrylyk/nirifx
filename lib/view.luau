--!nonstrict

local types = require("./types.luau")

local M = {}

local SIDEBAR_W = 248

local function curveIndex(s: types.State, crv: string): number
  for i, c in ipairs(s.curves) do
    if c == crv then
      return i - 1
    end
  end

  return 0
end

local function isApplied(s: types.State, name: string): (boolean, boolean)
  local onOpen = s.applied.open ~= nil and s.applied.open.shader == name
  local onClose = s.applied.close ~= nil and s.applied.close.shader == name

  return onOpen, onClose
end

local function statusPill(s: types.State)
  local onOpen, onClose = isApplied(s, (s.selected :: string))

  local text = "not applied"

  if onOpen and onClose then
    text = "on open + close"
  elseif onOpen then
    text = "on open"
  elseif onClose then
    text = "on close"
  end

  local live = onOpen or onClose

  return ui.row({
    paddingH = 8,
    paddingV = 3,
    radius = 999,
    fill = live and "primary/0.15" or "surface_variant",
    align = "center",
  }, {
    ui.label({ text = text, fontSize = 11, color = live and "primary" or "on_surface_variant" }),
  })
end

local function segmented(s: types.State, h: types.Handlers)
  local opts = { { "open", "Open" }, { "close", "Close" }, { "both", "Both" } }
  local btns = {}

  for _, o in ipairs(opts) do
    local m = o[1]

    table.insert(btns, ui.button({
      key = "mode-" .. m,
      text = o[2],
      flexGrow = 1,
      controlSize = "sm",
      selected = s.mode == m,
      variant = (s.mode == m) and "primary" or "outline",
      onClick = function()
        h.setMode(m)
      end,
    }))
  end

  return ui.row({ gap = 4, flexGrow = 1 }, btns)
end

local function timingRow(s: types.State, h: types.Handlers, dir: string)
  local isOpen = dir == "open"
  local dur = isOpen and s.openDur or s.closeDur
  local crv = isOpen and s.openCurve or s.closeCurve
  local onDur = isOpen and h.setOpenDur or h.setCloseDur
  local onCurve = isOpen and h.setOpenCurve or h.setCloseCurve

  local durCells = {}

  if s.mode == "both" then
    table.insert(durCells, ui.label({
      text = isOpen and "Open" or "Close",
      fontSize = 12,
      color = "on_surface_variant",
      width = 46,
    }))
  end

  table.insert(durCells, ui.label({ text = "Duration", fontSize = 12, color = "on_surface_variant" }))
  table.insert(durCells, ui.row({ gap = 4, align = "center" }, {
    ui.input({
      key = dir .. "-dur-" .. tostring(s.selected),
      value = dur,
      onChange = onDur,
      width = 60,
      controlSize = "sm",
    }),
    ui.label({ text = "ms", fontSize = 11, color = "on_surface_variant" }),
  }))

  local curveCells = {
    ui.label({ text = "Curve", fontSize = 12, color = "on_surface_variant" }),
    ui.select({
      key = dir .. "-crv-" .. tostring(s.selected),
      options = s.curves,
      selectedIndex = curveIndex(s, crv),
      onChange = onCurve,
      controlSize = "sm",
      flexGrow = 1,
    }),
  }

  return ui.row({ gap = 20, align = "center" }, {
    ui.row({ gap = 8, align = "center" }, durCells),
    ui.row({ gap = 8, align = "center", flexGrow = 1 }, curveCells),
  })
end

local function sidebar(s: types.State, h: types.Handlers)
  local cloning = s.status == "cloning"
  local favs, rest = {}, {}

  for _, name in ipairs(s.shaders) do
    if s.favorites[name] then
      table.insert(favs, name)
    else
      table.insert(rest, name)
    end
  end

  local ordered = favs

  for _, name in ipairs(rest) do
    table.insert(ordered, name)
  end

  local rows = {}

  for _, name in ipairs(ordered) do
    local n = name
    local onOpen, onClose = isApplied(s, n)
    local applied = onOpen or onClose
    local fav = s.favorites[n] == true
    local isSelected = n == s.selected

    local btn = ui.button({
      key = "s-" .. n .. (applied and "-a" or "-u"),
      text = n,
      glyph = fav and "star-filled" or nil,
      glyphSize = 8,
      contentAlign = "start",
      flexGrow = 1,
      controlSize = "sm",
      enabled = not cloning,
      selected = isSelected,
      variant = isSelected and "primary" or "ghost",
      onClick = function()
        h.select(n)
      end,
      onRightClick = function()
        panel.openContextMenu({
          items = {
            { id = "toggle-fav", label = fav and "Remove favorite" or "Add favorite" },
          },
          onActivate = "onFavContextActivate",
          context = n,
        })
      end,
    })

    if applied and not isSelected then
      table.insert(rows, ui.row({ key = "row-" .. n, fill = "primary/0.12", radius = 6 }, { btn }))
    else
      table.insert(rows, btn)
    end
  end

  local count = tostring(#s.shaders)

  return ui.column({ width = SIDEBAR_W, gap = 6, paddingH = 10, paddingV = 10 }, {
    ui.row({ align = "center", gap = 6 }, {
      ui.label({ text = "Shaders", fontSize = 13, fontWeight = "semibold", color = "on_surface", flexGrow = 1 }),
      ui.button({
        glyph = "refresh",
        variant = "ghost",
        controlSize = "sm",
        enabled = not cloning,
        onClick = h.fetch,
      }),
      ui.label({ text = count, fontSize = 12, color = "on_surface_variant" }),
    }),
    ui.scroll({ flexGrow = 1, gap = 4 }, rows),
  })
end

local function rightPane(s: types.State, h: types.Handlers)
  if #s.shaders == 0 then
    return ui.column({ flexGrow = 1, align = "center", justify = "center", gap = 10, padding = 16 }, {
      ui.label({ text = "No shaders yet.", color = "on_surface" }),
      ui.label({ text = "Fetch them from your shader repo.", color = "on_surface_variant" }),
      ui.button({
        text = "Fetch shaders",
        variant = "primary",
        enabled = s.status ~= "cloning",
        onClick = h.fetch,
      }),
    })
  end

  if not s.selected then
    return ui.column({ flexGrow = 1, align = "center", justify = "center", padding = 16 }, {
      ui.label({ text = "Select a shader to configure it.", color = "on_surface_variant" }),
    })
  end

  local onOpen, onClose = isApplied(s, s.selected)
  local live = onOpen or onClose

  local body = {
    ui.row({ align = "center", gap = 8 }, {
      ui.label({ text = s.selected, fontSize = 16, fontWeight = "semibold", color = "on_surface", flexGrow = 1 }),
      statusPill(s),
    }),
    ui.separator({ orientation = "horizontal" }),
    ui.row({ gap = 10, align = "center" }, {
      segmented(s, h),
    }),
  }

  if s.mode == "both" then
    table.insert(body, timingRow(s, h, "open"))
    table.insert(body, timingRow(s, h, "close"))
  else
    table.insert(body, timingRow(s, h, s.mode))
  end

  table.insert(body, ui.spacer({ key = "action-spacer", flexGrow = 1 }))
  table.insert(body, ui.row({ key = "action-row", align = "center", justify = "space_between" }, {
    ui.button({
      key = "action-clear",
      text = "Clear",
      variant = "ghost",
      enabled = live and s.status == "idle",
      onClick = h.clear,
    }),
    ui.button({
      key = "action-apply",
      text = "Apply",
      variant = "primary",
      enabled = s.status == "idle",
      onClick = h.apply,
    }),
  }))

  return ui.column({ flexGrow = 1, gap = 14, padding = 16 }, body)
end

function M.build(s: types.State, h: types.Handlers)
  local shell = {
    ui.row({ paddingH = 0, paddingV = 0, align = "center", gap = 8 }, {
      ui.glyph({ name = "sparkles", size = 18, color = "primary" }),
      ui.label({ text = "Nirifx", fontSize = 15, fontWeight = "semibold", color = "on_surface", flexGrow = 1 }),
      ui.button({ glyph = "close", variant = "ghost", controlSize = "sm", onClick = h.close }),
    }),
    ui.separator({ orientation = "horizontal", spacing = 2.5 }),
    ui.row({ flexGrow = 1 }, {
      sidebar(s, h),
      ui.separator({ orientation = "vertical" }),
      rightPane(s, h),
    }),
  }

  local note

  if s.errorMsg then
    note = ui.label({ text = s.errorMsg, color = "error" })
  elseif s.status == "applying" then
    note = ui.label({ text = "Applying…", color = "on_surface_variant" })
  end

  if note then
    table.insert(shell, ui.separator({ orientation = "horizontal" }))
    table.insert(shell, ui.row({ paddingH = 14, paddingV = 8 }, { note }))
  end

  return ui.column({ flexGrow = 1 }, shell)
end

return M
