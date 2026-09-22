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
  local out = kdl.buildAnimations(
    { glsl = "OPEN_SRC\n", duration = "250", curve = "ease-out-expo" },
    { glsl = "  CLOSE_SRC  ", duration = "300", curve = "linear" }
  )
  local want = 'animations {\n'
    .. '  window-open {\n    duration-ms 250\n    curve "ease-out-expo"\n    custom-shader r#"\nOPEN_SRC\n"#\n  }\n'
    .. '  window-close {\n    duration-ms 300\n    curve "linear"\n    custom-shader r#"\n  CLOSE_SRC\n"#\n  }\n}\n'
  ok(out == want, "both directions, independent timing (trailing glsl whitespace trimmed)")
end

do
  local out = kdl.buildAnimations({ glsl = "OPEN_SRC", duration = "120", curve = "linear" }, nil)
  local want = 'animations {\n'
    .. '  window-open {\n    duration-ms 120\n    curve "linear"\n    custom-shader r#"\nOPEN_SRC\n"#\n  }\n}\n'
  ok(out == want, "open-only omits the window-close block")
end

do
  ok(kdl.buildAnimations(nil, nil) == "// nirifx: nothing applied\n", "nothing applied -> inert comment")
end

do
  local once = kdl.withInclude("output {}\n")
  ok(once == 'output {}\ninclude "nirifx.kdl"\n', "include appended")
  ok(kdl.withInclude(once) == once, "idempotent")
  ok(kdl.withInclude('include "nirifx.kdl"\nbinds {}\n') == 'binds {}\ninclude "nirifx.kdl"\n', "stale include moved to last line")
end

print(("ok (%d checks)"):format(n))
