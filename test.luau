--!nocheck
-- Checks the pure KDL logic (lib/kdl.luau stays Luau-syntax-free so plain lua
-- can run it). The rest of the plugin uses Luau type syntax — check that with
-- `luau analyze` or luau-lsp in the editor.
-- Run: lua test.luau

local kdl = dofile("lib/kdl.luau")

local n = 0
local function ok(cond, msg)
  n = n + 1
  if not cond then error("FAIL: " .. msg, 2) end
end

do
  local out = kdl.buildAnimations("OPEN_SRC\n", "  CLOSE_SRC  ", "250", "ease-out-expo")
  local want = 'animations {\n'
    .. '  window-open {\n    duration-ms 250\n    curve "ease-out-expo"\n    custom-shader r#"\nOPEN_SRC\n"#\n  }\n'
    .. '  window-close {\n    duration-ms 250\n    curve "ease-out-expo"\n    custom-shader r#"\n  CLOSE_SRC\n"#\n  }\n}\n'
  ok(out == want, "override block exact shape (trailing glsl whitespace trimmed)")
end

do
  local once = kdl.withInclude("output {}\n")
  ok(once == 'output {}\ninclude "nirifx.kdl"\n', "include appended")
  ok(kdl.withInclude(once) == once, "idempotent")
  ok(kdl.withInclude('include "nirifx.kdl"\nbinds {}\n') == 'binds {}\ninclude "nirifx.kdl"\n', "stale include moved to last line")
end

print(("ok (%d checks)"):format(n))
