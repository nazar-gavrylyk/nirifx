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

function M.buildAnimations(openGlsl, closeGlsl, dur, crv)
  return table.concat({
    "animations {",
    childBlock("window-open", openGlsl, dur, crv),
    childBlock("window-close", closeGlsl, dur, crv),
    "}",
    "",
  }, "\n")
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
