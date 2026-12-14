<div align="center">

# MYHUD 1.0

**Your race. Your information. Your layout.**

A customizable racing HUD for Assetto Corsa and Custom Shaders Patch.

![Version](https://img.shields.io/badge/version-1.0-1689df?style=flat-square) ![CSP](https://img.shields.io/badge/CSP-tested%20on%200.2.11-333b46?style=flat-square) ![Languages](https://img.shields.io/badge/languages-42-1689df?style=flat-square)

[Features](#features) · [MFD](#multifunction-display-mfd) · [Replay](#replay-mode) · [Installation](#installation) · [Configuration](#configuration)

</div>

> [!NOTE]
> **A note from the creator**
>
> This entire project was created with the help of AI. MyHud is a free, non-commercial project, and you are welcome to use, modify, share or build upon it however you like, respecting any third-party licenses.
>
> I don't know whether there will be future updates. If something doesn't work the way you want, or you have an idea for a new feature, just give the MyHud package to your favourite AI agent and tell it what you want to change. That's exactly how I made it!
>
> The original goal of MyHud was to recreate the HUD functionality of Assetto Corsa Competizione (ACC). ACC is my main sim and the one I feel most attached to. I simply wasn’t satisfied with the other HUDs available for Assetto Corsa, so I decided to build something that suited my own needs. While the functionality is inspired by ACC, the visual design takes inspiration from Le Mans Ultimate (LMU).

![MyHud cockpit](assets/cockpit.webp)

MyHud brings lap timing, race information, car telemetry, multiclass standings and cockpit controls together in a modular Lua overlay. Use only the widgets you need, whether you are practising, qualifying, racing online or watching a replay.

## Cockpit guide

![Annotated cockpit guide](assets/cockpit-guide.png)

## Features

### Timing and race information

<img src="assets/timing.webp" alt="Timing panel" width="440">

| Display | Meaning |
| --- | --- |
| Current lap | Running lap time; red when the lap is invalid. |
| Delta | Difference against your valid personal best reference; green when gaining, red when losing. |
| BEST | Personal best; purple for the session-wide fastest lap, green for a personal best otherwise. |
| LAST | Previous lap; red when invalid. |
| PRED | Predicted lap time. |
| LAPS | Completed lap count. |
| PC clock | Local computer time, independent of the simulation clock. |
| Position | Driver number, short name and race position; class and overall positions in multiclass sessions. |

The session bar displays remaining session time (or lap progress in lap-based races), session type and optional **in-game time of day**. This is separate from the PC clock in the timing panel.

<img src="assets/position.webp" alt="Multiclass position widget" width="100"> <img src="assets/turn.webp" alt="Turn number and name" width="250">

The optional turn indicator shows the corner number and name when available, with track-data or geometry-based detection. Availability and accuracy depend on the circuit.

### Instruments and telemetry

![Instruments and tyres](assets/instruments.webp)

- RPM dial, gear, speed and pit status.
- Throttle, brake and clutch input bars, brake bias and available electronic settings.
- Fuel remaining, estimated laps remaining and consumption per lap.
- Four-wheel tyre pressures, core temperatures, inner/middle/outer tread temperature colours, compound and brake temperature indicators.
- Pressure correction values when target pressure data is available: the displayed difference indicates the adjustment towards the target.

<img src="assets/shift-lights.webp" alt="Shift light bar" width="320">

Separate progressive shift lights provide a visual RPM cue approaching the rev limiter.

### Track map

<img src="assets/map.webp" alt="Track map detail" width="250">

The configurable track map shows car positions and direction, with full-track and local views, rotation, range and class-colour options. Class colours apply to multiclass sessions. A **yellow dot** highlights a driver associated with a yellow-flag incident, helping you identify the affected car on the track map.

### Proximity radar

<img src="assets/radar.webp" alt="Proximity radar showing nearby cars and directional collision warnings" width="206">

The proximity radar helps you race side by side and stay aware of nearby traffic without looking away from the track. It displays the relative position, size and orientation of surrounding cars in real time.

| Indicator | Meaning |
| --- | --- |
| Green car | Your own car. |
| White car | Nearby opponent; distant cars fade out. |
| Yellow sector | An opponent is approaching within the warning range. |
| Red sector and red car | An opponent is critically close. |

Directional warnings cover the front, rear and both sides of the car. The radar automatically hides when no opponents are within range. Its position, scale, background transparency, grid opacity and critical-distance threshold are configurable.

### Standings

![Full standings](assets/standings.webp)

A dedicated standings table displays drivers, car numbers, classes, best laps, total times and intervals as appropriate to the session. Official session best-lap data is used for the standings, including AI and online drivers. Race intervals update at sector crossings. The fastest lap is highlighted in purple. A dedicated binding can show the full table.

## Multifunction display (MFD)

Switch between Relative, Overall, Electronics, Pit Strategy and hidden mode using configurable controls.

### Relative

<img src="assets/relative.webp" alt="Relative MFD" width="390">

Shows nearby traffic across all classes: up to four drivers ahead and three behind, with your own row in the centre when enough drivers are available. Orange positive gaps identify cars ahead; cyan negative gaps identify cars behind. Driver numbers and class badges make traffic easier to identify. After a driver crosses the line, the gap can temporarily show their last lap for five seconds, with validity colouring when confirmed.

### Overall

<img src="assets/overall.webp" alt="Overall MFD" width="520">

Class-focused race standings, with best lap, total time and interval. Shows nearby positions in your class and retains the class leader when outside the local group. The class fastest lap is purple. Your own position is highlighted with a white chip in live MFD standings.

### Electronics

<img src="assets/electronics.webp" alt="Electronics MFD" width="390">

Adjust supported cockpit controls without leaving the driving view: brake bias, ABS, TC, TC2, engine map, engine braking, lights, wipers and indicators. Entries depend on the car. Increase/decrease controls wrap supported ranges; TC2 and engine map use native CSP commands and depend on the car/game implementation.

### Pit Strategy

<img src="assets/pit-strategy.webp" alt="Pit Strategy MFD" width="390">

Manage available pit presets, fuel to add, tyre compound, individual tyre pressures, wing settings and repairs. The manual pit limiter is located here when supported and not forced automatically by the game. Supported values wrap at the ends of their ranges. Grip, air/track temperatures and wind information provide additional context.

## Fuel calculator

<img src="assets/fuel-calculator.webp" alt="Fuel calculator overlay" width="420">

Plan race fuel using race duration or lap count, qualifying best lap and measured fuel consumption. For timed races, estimated laps are rounded up; an optional extra lap can be included. Required fuel is rounded up to whole litres. Manual inputs are available in the calculator settings. The qualifying overlay keeps the key values visible without opening the settings window. Garage visibility depends on CSP's UI callbacks and is not guaranteed.

## Replay mode

![Annotated replay guide](assets/replay-guide.png)

A dedicated layout automatically replaces the live HUD during replay. Follow the selected car with a scrollable Relative list (up to 20 visible drivers), optional map, gear/speed/RPM display, separate vertical pedal inputs, lap counter and corner indicator. Replay has independent widget positions, scaling and opacity. Electronics, pit controls and Real Penalty badges are not part of the dedicated replay layout.

**Designed for easy replay navigation and stewarding.** The replay widgets make it easier to follow drivers, locate incidents and understand the race context. The dedicated pedal display keeps throttle, brake and clutch inputs visible alongside the on-track action, helping race stewards review incident reports without having to take their eyes off the replay or switch between telemetry apps.

As a steward at Low Fuel Motorsport (LFM) myself, nothing would make me happier than seeing drivers submit incident reports with MyHud visible in their replay footage.

## Real Penalty integration (experimental)

| Badge | Meaning |
| --- | --- |
| 🔴 **SG** | Stop & Go |
| 🔴 **DT** | Drive Through |
| 🔴 **DSQ** | Disqualification |
| 🔴 **P** | Time penalty |

MyHud attempts to read local Real Penalty session logs in online sessions and display red badges with white text in the main standings, Relative and Overall. Recognized served or cleared penalties are removed. No additional network connection is made by this integration. Real Penalty must already be installed and producing compatible logs. This feature has not yet been verified in a live race with actual penalties; log formats and file access may affect results.

## Installation

1. Install Assetto Corsa and Custom Shaders Patch (CSP 0.2.11 was used for development/testing).
2. Download the MyHud release ZIP from this repository's Releases section once published.
3. Extract into the Assetto Corsa root directory, keeping `apps/lua/MyHud/` intact. Or simply drag and drop the .zip file into Content Manager
4. Enable MyHud in the in-game app sidebar (and Content Manager app settings if required).
5. Open **MyHud 1.0** and configure widgets and controls.

No separate MyHud camera script is required. Real Penalty is optional.

## Configuration

Enable individual widgets, drag them into place in layout editing mode, adjust scale and opacity, and configure keyboard or wheel bindings. Live and replay layouts are independent. Two control profiles are available. The release starts with factory layout settings and unassigned controls; the first launch may reset older development settings.

For shared camera/MFD buttons, unbind the corresponding look controls in Content Manager, set Look back and Side views to OFF in MyHud, and assign Look Left/Right/Back in MyHud itself. Camera movement is allowed in hidden, Relative and Overall modes, and blocked in Electronics and Pit Strategy.

The application includes 42 selectable interface languages and in-app configuration guidance. Some motorsport abbreviations and car-provided labels remain unchanged.

All 42 language versions were prepared with the help of AI, so apologies if some translations sound a little odd or unnatural.

## Compatibility and feedback

MyHud is intended for single-player, online and replay use. Available telemetry, electronic controls, pit options and corner names vary by car, track and CSP version. Report issues with your CSP version, car, track, session type and a screenshot where possible.

---

<div align="center">

**MyHud 1.0** · Built for Assetto Corsa

</div>

*And yes, this GitHub README was written with the help of AI too.*
