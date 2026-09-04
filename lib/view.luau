--!nonstrict

local types = require("./types.luau")

local M = {}

function M.build(s: types.State, h: types.Handlers)
  local children = {}

  table.insert(children, ui.row({ align = "center", justify = "space_between", gap = 8 }, {
    ui.label({ text = "nirifx", fontSize = 16, fontWeight = "bold", color = "on_surface", flexGrow = 1 }),
    ui.button({ glyph = "close", variant = "ghost", onClick = h.close }),
  }))

  if s.errorMsg then
    table.insert(children, ui.label({ text = s.errorMsg, color = "error" }))
  elseif s.status == "cloning" then
    table.insert(children, ui.label({ text = "Fetching shaders…", color = "on_surface_variant" }))
  elseif s.status == "applying" then
    table.insert(children, ui.label({ text = "Applying…", color = "on_surface_variant" }))
  end

  if #s.shaders == 0 then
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
  else
    local rows = {}

    for _, name in ipairs(s.shaders) do
      local n = name

      table.insert(rows, ui.button({
        key = "s-" .. n,
        text = n,
        contentAlign = "start",
        variant = (n == s.selected) and "primary" or "ghost",
        onClick = function()
          h.select(n)
        end,
      }))
    end

    table.insert(children, ui.scroll({ flexGrow = 1, gap = 2 }, rows))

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
        ui.input({ key = "dur-" .. s.selected, value = s.duration, onChange = h.setDuration }),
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

  table.insert(children, ui.label({
    text = s.applied and ("Applied: " .. s.applied) or "Applied: none",
    color = "on_surface_variant",
  }))

  return ui.column({ flexGrow = 1, gap = 10 }, children)
end

return M
