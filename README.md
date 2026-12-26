# nirifx

A [Noctalia](https://github.com/noctalia-dev/noctalia-shell) panel plugin for browsing
[niri](https://github.com/YaLTeR/niri) window-open/close GLSL shaders and applying
them without hand-editing your niri config.

All shaders live in [nazar-gavrylyk/niri-shaders](https://github.com/nazar-gavrylyk/niri-shaders).

## Preview

![nirifx panel](assets/preview.png)

## Install

1. Copy this folder into Noctalia's plugin directory and enable **nirifx** in
   **Settings → Plugins**. You need `git` on your PATH.
2. Bind a key in your niri `config.kdl`:

   ```kdl
   binds {
       Mod+Shift+A { spawn "noctalia" "msg" "panel-toggle" "nazar/nirifx:panel"; }
   }
   ```

## Usage

- **Fetch shaders** shallow-clones the [shader repo](https://github.com/nazar-gavrylyk/niri-shaders) (or your own, see Settings). The refresh icon runs `git pull`.
- **Pick a shader.** Its row shows where it's applied. Right-click a row to mark it as a favorite, and favorites stay at the top.
- **Choose Open, Close or Both.** Each direction is independent and has its own duration and curve, which start from the shader's `config`.
- **Apply** writes `nirifx.kdl` next to `config.kdl` and adds `include "nirifx.kdl"` as the last line. niri merges it over your animations and hot-reloads.
- **Clear** removes the shader. Once nothing is applied, `nirifx.kdl` is left empty (just a comment) and niri goes back to your own animations.

## Settings

| Key | Default |
|---|---|
| niri config path | `~/.config/niri/config.kdl` |
| Shader repo URL | `https://github.com/nazar-gavrylyk/niri-shaders.git` |

## Layout

```
panel.luau         entry: state, handlers, Apply/Clear orchestration, onOpen
lib/types.luau     shared Luau types: Status, Mode, Slot, State, Handlers
lib/kdl.luau       pure text: buildAnimations(open?, close?), withInclude
lib/shaders.luau   repo clone/pull, list, per-shader config + glsl
lib/view.luau      build(state, handlers) -> two-pane ui tree
```

## Development

`lua test.luau` checks the KDL compose and include logic. Type-check the rest
with `luau analyze` or luau-lsp.

## License

[MIT](LICENSE)
