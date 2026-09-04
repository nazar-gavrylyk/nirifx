# nirifx

Noctalia panel plugin to browse niri's window-open/close GLSL shaders and apply
one without hand-editing your niri config.

## Setup

1. Install this folder into Noctalia's plugin directory and enable it in
   **Settings → Plugins**. Needs `git` on PATH.
2. Bind a key in your niri `config.kdl`:

     ```kdl
     binds {
         Mod+Shift+A { spawn "noctalia" "msg" "panel-toggle" "nazar/nirifx:panel"; }
     }
     ```

## Use

- **Fetch shaders** — shallow-clones the shader repo into the plugin data dir
  (once; **Refresh** does `git pull`).
- Pick a shader; duration/curve seed from its `config`, both editable.
- **Apply** — writes an `animations { window-open / window-close }` override to
  `nirifx.kdl` next to your `config.kdl`, and ensures `include "nirifx.kdl"` is
  the last line of `config.kdl`. niri merges it over your other animation
  settings, hot-reloads; open/close a window to see it.

## Settings

- **niri config path** — default `~/.config/niri/config.kdl`.
- **Shader repo URL** — default `https://github.com/nazar-gavrylyk/niri-shaders.git`.

## Layout

```
panel.luau        entry: state, handlers, Apply orchestration, onOpen
lib/types.luau     shared Luau types — Status, State, Handlers
lib/kdl.luau       pure text — buildAnimations, withInclude
lib/shaders.luau   repo clone/pull, list, per-shader config + glsl
lib/view.luau      build(state, handlers) -> ui tree
```

## Dev

`lua test.luau` — checks the KDL compose / include logic. `lib/kdl.luau` stays
free of Luau-only syntax so plain `lua` runs it; type-check the rest with
`luau analyze` or luau-lsp.
