--!nonstrict

local types = require("./types.luau")

local M = {}

local function appendStatus(children, s: types.State)
  if s.errorMsg then
    table.insert(children, ui.label({ text = s.errorMsg, color = "error" }))
    return
  end

  if s.status == "cloning" then
    table.insert(children, ui.label({ text = "Fetching shaders…", color = "on_surface_variant" }))
    return
  end

  if s.status == "applying" then
    table.insert(children, ui.label({ text = "Applying…", color = "on_surface_variant" }))
  end
end

local function appendEmpty(children, s: types.State, h: types.Handlers)
  table.insert(children, ui.label({
    text = "No shaders yet. Fetch them from your niri-shaders repo.",
    color = "on_surface_variant",
  }))

  table.insert(children, ui.button({
    text = "Fetch shaders",
    variant = "primary",
    enabled = s.status ~= "cloning",
    onClick = h.fetch,
  }))
end

local function appendShaders(children, s: types.State, h: types.Handlers)
  local COLS = 3
  local grid, cells = {}, {}

  for _, name in ipairs(s.shaders) do
    local n = name

    table.insert(cells, ui.button({
      key = "s-" .. n,
      text = n,
      contentAlign = "start",
      flexGrow = 1,
      variant = (n == s.selected) and "primary" or "ghost",
      onClick = function()
        h.select(n)
      end,
    }))

    if #cells == COLS then
      table.insert(grid, ui.row({ gap = 6 }, cells))
      cells = {}
    end
  end

  if #cells > 0 then
    while #cells < COLS do
      table.insert(cells, ui.spacer({ flexGrow = 1 }))
    end
    table.insert(grid, ui.row({ gap = 6 }, cells))
  end

  table.insert(children, ui.scroll({ flexGrow = 1, gap = 6 }, grid))

  if s.selected then
    local idx = 1

    for i, c in ipairs(s.curves) do
      if c == s.curve then
        idx = i
        break
      end
    end

    table.insert(children, ui.row({ gap = 8, align = "center" }, {
      ui.label({ text = "Duration (ms)", color = "on_surface_variant" }),
      ui.input({ key = "dur-" .. s.selected, value = s.duration, onChange = h.setDuration, width = 60 }),
      ui.label({ text = "Curve", color = "on_surface_variant" }),
      ui.select({ options = s.curves, selectedIndex = idx - 1, onChange = h.setCurve }),
    }))
  end

  table.insert(children, ui.row({ gap = 8, justify = "space_between", align = "center" }, {
    ui.button({ text = "Refresh", variant = "ghost", enabled = s.status ~= "cloning", onClick = h.fetch }),
    ui.button({
      text = "Apply",
      variant = "primary",
      enabled = s.selected ~= nil and s.status == "idle",
      onClick = h.apply,
    }),
  }))
end

function M.build(s: types.State, h: types.Handlers)
  local children = {}

  table.insert(children, ui.row({ align = "center", justify = "space_between", gap = 8 }, {
    ui.glyph({ name = "sparkles", size = 18, color = "primary" }),
    ui.label({ text = "Nirifx", fontSize = 16, fontWeight = "bold", color = "on_surface", flexGrow = 1 }),
    ui.button({ glyph = "close", variant = "ghost", onClick = h.close }),
  }))

  appendStatus(children, s)

  if #s.shaders == 0 then
    appendEmpty(children, s, h)
  else
    appendShaders(children, s, h)
  end

  table.insert(children, ui.label({
    text = s.applied and ("Applied: " .. s.applied) or "Applied: none",
    color = "on_surface_variant",
  }))

  return ui.column({ flexGrow = 1, gap = 10 }, children)
end

return M
