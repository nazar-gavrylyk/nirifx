--!nonstrict

local M = {}

local function childBlock(name, glsl, dur, crv)
  glsl = string.gsub(glsl, "\r\n", "\n")
  glsl = (string.gsub(glsl, "%s+$", ""))

  return table.concat({
    "  " .. name .. " {",
    "    duration-ms " .. dur,
    '    curve "' .. crv .. '"',
    '    custom-shader r#"',
    glsl,
    '"#',
    "  }",
  }, "\n")
end

-- open / close: { glsl: string, duration: string, curve: string } or nil.
-- Only the directions that are set get a child block; niri merges the rest from
-- the user's own config. Both nil -> an inert comment (include line stays put).
function M.buildAnimations(open, close)
  if not open and not close then
    return "// nirifx: nothing applied\n"
  end

  local parts = { "animations {" }

  if open then
    table.insert(parts, childBlock("window-open", open.glsl, open.duration, open.curve))
  end

  if close then
    table.insert(parts, childBlock("window-close", close.glsl, close.duration, close.curve))
  end

  table.insert(parts, "}")
  table.insert(parts, "")

  return table.concat(parts, "\n")
end

function M.withInclude(cfg)
  cfg = string.gsub(cfg, "\r\n", "\n")

  local kept = {}

  for line in string.gmatch(cfg .. "\n", "(.-)\n") do
    if not string.match(line, '^%s*include%s+"nirifx%.kdl"%s*$') then
      table.insert(kept, line)
    end
  end

  while #kept > 0 and string.match(kept[#kept], "^%s*$") do
    table.remove(kept)
  end

  table.insert(kept, 'include "nirifx.kdl"')
  table.insert(kept, "")

  return table.concat(kept, "\n")
end

return M
