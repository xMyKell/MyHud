# MyHud 1.0

**Interactive HUD for Assetto Corsa — inspired by ACC functionality and ACC / LMU visuals.**

MyHud brings configurable racing information, multiclass standings and an interactive multifunction display (MFD) to Assetto Corsa. It is a Lua app developed with the help of AI.

![Version](https://img.shields.io/badge/version-1.0-blue) ![CSP](https://img.shields.io/badge/CSP-0.2.8%2B-orange) ![Lua](https://img.shields.io/badge/Lua-app-blue)

> Requires Custom Shaders Patch (CSP) 0.2.8 or newer. No Python required.

## Features

- **Timing:** position, laps, BEST / LAST / PRED, stopwatch, delta and session clock. Invalid laps are highlighted in red.
- **Car telemetry:** fuel consumption, TC, ABS, brake bias, RPM LEDs and three pedal indicators.
- **Tyres and brakes:** pressure (psi), temperature (°C) and target pressure deviation.
- **Multiclass racing:** class badges, car numbers, custom class colours and manual class assignment.
- **Radar and track map:** adjustable range, transparency, grid opacity and proximity warning distance.
- **Custom layout:** move, scale, dim and toggle individual widgets.
- **Controls:** keyboard and wheel bindings, with Round and GT wheel profiles.
- **Replay support:** timing and pedal information; driver selection through standings.

## Multifunction display (MFD)

Switch between four pages using keyboard or wheel buttons.

| Relative | Overall |
| :---: | :---: |
| <img src="docs/screenshots/mfd-relative.png" width="380" alt="Relative MFD"> | <img src="docs/screenshots/mfd-overall.webp" width="380" alt="Overall MFD"> |
| Nearby cars and time gaps | Race standings, class and car number |
| **Car electronics** | **Pit stop** |
| <img src="docs/screenshots/mfd-electronics.png" width="380" alt="Car electronics"> | <img src="docs/screenshots/mfd-pitstop.png" width="380" alt="Pit stop"> |
| Adjust supported car settings | Fuel, tyres and pressures via AC Quick Pitstop |

## HUD configuration

### Widgets

Enable only the information you need: timing, clocks, gauges, tyres, standings, map, radar and MFD. Radar settings include transparency, grid opacity and warning distance.

<img src="docs/screenshots/settings-widgets.webp" width="650" alt="Widgets settings">

### Bindings

Assign keyboard shortcuts or wheel buttons. Round and GT profiles allow separate control configurations. Standings can also use a hold-to-show mode.

<img src="docs/screenshots/settings-bindings.webp" width="650" alt="Bindings settings">

### Layout

Drag widgets with the mouse or adjust their X/Y position, scale and dimming individually. Global HUD scaling, dimming, CSP blur control and reset options are available.

<img src="docs/screenshots/settings-layout.webp" width="650" alt="Layout settings">

### MFD settings

Enable or disable individual MFD pages, configure navigation and adjust look-back and side-view behaviour.

<img src="docs/screenshots/settings-mfd.webp" width="650" alt="MFD settings">

### Fuel calculator

Use automatic AC/HUD values or enter race laps and consumption manually. The calculator displays required fuel, rounded-up litres, tank capacity and reserve. The original project also supports measured consumption and timed-race lap estimation.

<img src="docs/screenshots/settings-fuel.webp" width="650" alt="Fuel calculator settings">

### Map and car classes

Choose full-track or local-range map mode, orient the map in the direction of travel and customise class colours. Assign classes automatically or manually for individual car models.

Supported class labels shown in the menu: CUP, GT3, LMP1, LMP2 and TCR.

<img src="docs/screenshots/settings-map.webp" width="650" alt="Map and class settings">

## In-game previews

| Timing | Track map |
| :---: | :---: |
| <img src="docs/screenshots/timing.png" width="397" alt="Timing widget"> | <img src="docs/screenshots/map.png" width="282" alt="Track map"> |

<img src="docs/screenshots/widgets.png" width="586" alt="Tyres, fuel, gauges and pedals">

## Default keyboard bindings

| Action | Key |
| --- | --- |
| Standings | `Alt+T` |
| Standings page | `Alt+N` |
| Toggle HUD | `Alt+U` |
| Next / previous MFD page | `→` / `←` |
| Hide MFD | `Alt+O` |
| MFD up / down | `Alt+I` / `Alt+K` |
| Decrease / increase | `Alt+J` / `Alt+L` |
| Apply | `Alt+V` |

## Installation

1. Install CSP 0.2.8 or newer.
2. Drag the **MyHud application ZIP** into Content Manager and install it.
3. Start a session and open MyHud from the in-game apps bar.

For manual installation, extract the application's `apps` folder into your Assetto Corsa directory. The expected path is `assettocorsa/apps/lua/MyHud/MyHud.lua`.

To uninstall, remove `apps/lua/MyHud`.

### Sharing MFD and camera controls

If you use the same buttons for MFD navigation and camera views, unbind **Look Left / Look Right / Look Back** in Content Manager under Settings → Assetto Corsa → Controls, then configure the corresponding options in MyHud.

## Languages

42 languages, according to the original project documentation. Translations were AI-generated and may contain inaccuracies.

## License

MIT, as stated in the original project README. See the repository's `LICENSE` file. Bundled Roboto Condensed fonts are licensed under SIL Open Font License 1.1 (`apps/lua/MyHud/OFL.txt`).
