# Christmas UI

A Christmas-themed interface library for Roblox, written in Luau. One
`ScreenGui`, one animation clock, no images, no dependencies. It ships as a
single `.lua` you can drop in as a LocalScript or run from an executor.

## Install

**As a LocalScript (recommended).** The script is [`ChristmasUI.lua`](ChristmasUI.lua)
at the top of the repository — open it, tap **Raw** (or *Download raw file*) and
copy it, then make a `LocalScript` in `StarterPlayer > StarterPlayerScripts`
and paste it in. It runs once per client and opens the showcase window.

**From an executor.** Execute the same file. It prefers `gethui()` when the
executor offers it, and falls back to `PlayerGui`.

The built file is self-contained: a private `require` is defined at the top, so
there is nothing else to copy.

## Quick start

```lua
local library = UI.new({ Theme = "candy", SnowDensity = 80 })

local window = library:Window({
    Title = "My Script",
    Subtitle = "v1.0  ·  my first interface",
    Size = Vector2.new(620, 480),
})

local main = window:Tab("Main")

main:Label({ Text = "Welcome.", Muted = true })
main:Divider()
main:Toggle({ Name = "Infinite ammo", Callback = function(t) print(t:GetValue()) end })
main:Slider({ Name = "Speed", Min = 0, Max = 100, State = 40, Suffix = "%" })
main:Button({ Name = "Do the thing", Callback = function() library:Notify({ Title = "Done" }) end })

library:Notify({ Title = "Loaded", Body = "Have a good one.", Icon = "❄" })
```

Use the library file on its own (`dist/ChristmasUI.Library.lua`) and it returns
`UI` instead of opening the demo.

## Sizzle

* Snowfall with depth: near flakes are bigger, brighter, faster and twinkle.
* Aurora veils that rotate, breathe and drift behind the windows.
* A twinkling starfield.
* Animated candy-cane stripe along the top of every window.
* Shimmering window title, fairy lights strung under it, breathing border glow.
* Spring-driven tab indicator, window dragging and toggle knobs.
* Ripple + squash on every press, confetti bursts for the big moments.
* Toasts that slide in with a soft overshoot, drain a progress bar, pause on
  hover and collapse their own gap on the way out.

Everything animates through a single `Clock`. It switches to `RenderStepped`
on clients so motion is committed with the frame, and the connection closes
when nothing is moving, so an idle interface costs nothing per frame.

## Themes

`candy`, `northpole`, `aurora`, `cocoa`, `eggnog` (light). Switch at runtime
with `library:SetTheme("northpole")` or `library:NextTheme()`.

```lua
library.Theme:Register("mine", {
    Background = Color3.fromRGB(12, 12, 16),
    Background2 = Color3.fromRGB(20, 20, 26),
    Surface = Color3.fromRGB(24, 24, 32),
    Surface2 = Color3.fromRGB(34, 34, 44),
    Surface3 = Color3.fromRGB(46, 46, 58),
    Stroke = Color3.fromRGB(255, 255, 255),
    StrokeTransparency = 0.86,
    Text = Color3.fromRGB(245, 245, 250),
    TextMuted = Color3.fromRGB(170, 170, 185),
    TextDim = Color3.fromRGB(120, 120, 135),
    Accent = Color3.fromRGB(255, 90, 110),
    Accent2 = Color3.fromRGB(70, 220, 160),
    Accent3 = Color3.fromRGB(255, 210, 120),
    Danger = Color3.fromRGB(255, 110, 110),
    Success = Color3.fromRGB(90, 225, 160),
    Warn = Color3.fromRGB(255, 200, 110),
    Snow = Color3.fromRGB(255, 250, 252),
    Shadow = Color3.fromRGB(0, 0, 0),
    Aurora = { Color3.fromRGB(255, 76, 94), Color3.fromRGB(56, 214, 148) },
})
library:SetTheme("mine")
```

Missing tokens fall back to `candy`, so a partial preset still works.

## Widgets

Every control is one row in a vertical list. Row heights are shared
(`Row.Heights.Control = 38`, `Tall = 56`, `Section = 30`), so pages line up
pixel for pixel.

| Call | Notes |
| --- | --- |
| `page:Label{ Text, Style }` | `Style`: `Body`, `Muted`, `Heading`, `Caption`, `Accent` |
| `page:Badge{ Text, Kind }` | `Kind`: `accent`, `success`, `warn`, `danger`, `muted` |
| `page:Button{ Name, Description, Callback, Icon, Danger, Variant }` | `Variant`: `row`, `primary`; returns `:Click()`, `:Pulse()` |
| `page:Toggle{ Name, State, Callback }` | Callback gets the toggle: `t:GetValue()` |
| `page:Slider{ Name, Min, Max, State, Decimals, Suffix, Callback }` | Callback gets `(self, value)` |
| `page:Dropdown{ Name, Options, State, Callback }` | `:SetOptions`, `:SetOpen` |
| `page:Input{ Name, Placeholder, Text, Width, Callback }` | Callback gets `(self, text, enterPressed)` |
| `page:Keybind{ Name, State, Callback }` | Backspace clears, Escape cancels |
| `page:Section{ Name, Collapsed }` | Returns a container: nest controls in it; `section:SetExpanded(bool)` / `section:ToggleExpanded()` |
| `page:Divider{ Gap }`, `page:Space(h)` | |

`page` is a `Tab` or a `Section`. Both accept widgets directly.

## Window and notifications

```lua
window:Tab({ Name = "Home", Icon = "❄" })
window:SelectTab(tab)
window:SetTitle("New title")
window:SetPosition(24, 24)   -- clamped to the screen, cancels a drag
window:GetPosition()
window:SetMinimized(true)
window:Close()           -- Destroy(), or your OnClose
window:Destroy()

library:Notify({ Title = "Saved", Body = "Nice.", Icon = "✓", Kind = "success", Duration = 4 })
library:Celebrate(24)    -- confetti burst
```

`Kind` is `info`, `success`, `warn` or `danger` and colours the icon and bar.

## Configuration

```lua
UI.new({
    Theme = "candy",
    Snow = true, SnowDensity = 70,
    Aurora = true,
    Stars = true, StarCount = 60,
    Name = "ChristmasUI", DisplayOrder = 999,
})
```

Runtime: `SetSnow`, `SetSnowDensity`, `SetAurora`, `SetAuroraIntensity`,
`SetStars`, `SetTheme`, `NextTheme`, `Celebrate`, `Destroy`.

## Layout

| Layer | Z | Holds |
| --- | --- | --- |
| Backdrop | 1 | aurora veils, stars |
| Snow | 2 | flakes |
| Windows | 3 | windows |
| Overlay | 5 | notifications, confetti |

## Building

Sources live in `src/`, the showcase in `examples/Demo.lua`, the suite in
`tests/Tests.lua`. `build.lua` wraps every module in a private loader and
emits three files:

| File | Contents |
| --- | --- |
| `ChristmasUI.lua` (repo root) | library + showcase + tests. This is the one to run. |
| `dist/ChristmasUI.Library.lua` | library only, `return UI` |
| `dist/ChristmasUI.Tests.lua` | suite only, prints the report |

```bash
lua5.4 build.lua      # or: luau build.lua
```

Every push to `main` runs the same thing on GitHub Actions
(`.github/workflows/build.yml`): the Luau compiler checks every module and
every finished bundle, `tools/verify.luau` drives a real library, window,
tabs, widgets and toasts against a stubbed Roblox API for 120 frames, the
in-game suite is run, and the rebuilt `ChristmasUI.lua` is committed back to
the top of the repo. The three bundles are also uploaded as the
`ChristmasUI-dist` artifact.

## Tests

In game: open the About tab and press **Run self tests**. It prints a report
and shows a toast with the counts. From a script:

```lua
local report = require("Tests").run()
print(report.Passed, report.Failed)
```

The suite covers easing, colour maths, key names, signals, the maid, themes,
spring convergence and sleep, the clock, and every widget end to end — building,
driving and destroying a real window.

## Layout of the source

```
src/Core/     Clock, Signal, Maid, Util, Root, UI
src/Theme/    Theme, Fonts
src/Anim/     Easing, Tween, Spring, Snow, Stars, Aurora, Fx
src/Widgets/  Container, Row, Creator, Label, Badge, Button, Toggle, Slider,
              Dropdown, Input, Keybind, Section, Tab, Notification, Window
```

`Row` is the shared card primitive every control is built on: it owns the
height, corners, stroke, hover wash, press squash and ripple. Adding a new
control means drawing on a `Row`, not re-implementing one.

## License

MIT.
