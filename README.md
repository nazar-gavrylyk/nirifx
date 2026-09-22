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

The panel is two panes: a scrollable shader list on the left (with a refresh
icon and the shader count), the config for the selected shader on the right.

- **Fetch shaders** — shallow-clones the shader repo into the plugin data dir
  (once; the refresh icon does `git pull`).
- Pick a shader. Its name shows where it is currently applied
  (`on open` / `on close` / `on open + close` / `not applied`).
- **Apply to** — choose `Open`, `Close`, or `Both`. `window-open` and
  `window-close` are independent: you can run one shader on open and a different
  one on close, each with its own duration and curve. Duration/curve seed from
  the shader's `config`, both editable.
- **Apply** — writes only the chosen direction(s) to `nirifx.kdl` next to your
  `config.kdl`, and ensures `include "nirifx.kdl"` is the last line of
  `config.kdl`. niri merges it over your other animation settings, hot-reloads;
  open/close a window to see it.
- **Clear** — removes the selected shader from the chosen direction(s). When
  nothing is left applied, `nirifx.kdl` becomes an inert comment and niri falls
  back to your own animation config (the `include` line stays).

## Settings

- **niri config path** — default `~/.config/niri/config.kdl`.
- **Shader repo URL** — default `https://github.com/nazar-gavrylyk/niri-shaders.git`.

## Layout

```
panel.luau        entry: state, handlers, Apply/Clear orchestration, onOpen
lib/types.luau     shared Luau types — Status, Mode, Slot, State, Handlers
lib/kdl.luau       pure text — buildAnimations(open?, close?), withInclude
lib/shaders.luau   repo clone/pull, list, per-shader config + glsl
lib/view.luau      build(state, handlers) -> two-pane ui tree
```

## Dev

`lua test.luau` — checks the KDL compose / include logic. `lib/kdl.luau` stays
free of Luau-only syntax so plain `lua` runs it; type-check the rest with
`luau analyze` or luau-lsp.
