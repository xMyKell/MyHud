MyHud

(AI) Assetto Corsa interactive HUD, made better.

This HUD tries to mimic Assetto Corsa Competizione functionality. I mainly play ACC and found AC1 lacking a few things.

I don't care what you do with it: share it, edit it, whatever you want. I didn't spend a dime on it. It was fully made with a free month of an AI agent plus a bit of time "vibeprompting".

Functionality is inspired by ACC. The look is a mix of ACC and LMU.

Requires Custom Shaders Patch (CSP) 0.2.8 or newer. It is a Lua app, no Python needed.

Features

MFD (operated from wheel buttons, gamepad or keyboard)

Relative: up to three cars ahead and three behind, with gaps in seconds
Overall: seven standings positions around yours (gap to leader in a race, gap to the best lap in practice and qualifying)
Car Electronics: the settings your car exposes (engine map and more)
Pitstop: fuel, tyres and pressures through AC's Quick Pitstop
Column order: position, name, class, car number

Timing

BEST, LAST, PRED and delta, with a purple BEST when you have the fastest valid lap
Invalid laps shown in red, using CSP's lap decision
Class position and overall position in multiclass races

Classes

Class badges, car numbers and custom class colours in the MFD and the big standings table
Manual class assignment per car model when the class isn't recognised

Widgets

Radar, track map, tyres (pressure, temperatures, brakes), fuel calculator, pedals, RPM LEDs
Big standings table with best laps and sectors
Every widget can be moved, scaled and toggled in the Layout tab

Other

Replay support: click a name to switch the camera, and the HUD shows the inputs (pedals and steering) of the selected driver
Two wheel profiles (Round and GT)
42 languages
Install
Drag the ZIP into Content Manager and install it.
Start a new session.
Open MyHud from the apps bar on the right edge of the screen.

If Content Manager doesn't recognise the package, extract the apps folder into your Assetto Corsa folder. You should end up with assettocorsa\apps\lua\MyHud\MyHud.lua.

To uninstall, delete apps\lua\MyHud.

Using the same buttons for the MFD and looking around

If the MFD uses the same buttons as the in-game look controls, unbind Look Left / Look Right / Look Back in Content Manager (Settings > Assetto Corsa > Controls). After unbinding, looking around still works with the same buttons.
