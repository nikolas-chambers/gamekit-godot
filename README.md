# GameKit Demo

A small cross-platform 3D game demo built with **Godot 4.7.2**. One project, three playable games, shared code and assets.

## Games

- **Action** — third-person courtyard combat: defeat six guardians.
- **FPS** — arena shooting with six targets.
- **Racing** — one-lap, eight-checkpoint time trial.

## Platforms

| Target | Export preset | Status |
|---|---|---|
| Android (arm64) | `Android` | APK |
| Linux x86_64 | `Linux` | export template |
| Windows x86_64 | `Windows` | export template |
| Switch homebrew | `Nintendo Switch` | `.nro`, via exporter addon |

The Switch addon comes from [nikolas-chambers/godot-platform-switch](https://github.com/nikolas-chambers/godot-platform-switch) (`aarch64-exporter` branch for arm64 hosts). Copy its `addons/switch_exporter` folder here and install its `templates/debug` / `templates/release` files before exporting.

## Layout

```
project.godot, Main.tscn        entry point and game menu
Scripts/GameKit.gd              shared input, materials, environment, quality
Scripts/Action* / Fps* / Racing*   per-game scenes and controllers
Art/                            CC0 textures and HDRIs from Poly Haven
addons/switch_exporter/         vendored Switch export plugin
export_presets.cfg              all export targets
```

## Build

Requires Godot 4.7.2 export templates, JDK 17+ and Android SDK 35 for Android.

```sh
godot --headless --path . --export-debug "Android" build/android/gamekit.apk
godot --headless --path . --export-release "Linux" build/linux/gamekit.x86_64
godot --headless --path . --export-release "Windows" build/windows/gamekit.exe
godot --headless --path . --export-release "Nintendo Switch" build/switch/gamekit.nro
```

## Controls

WASD move, mouse look, J / left click attack, K dodge, Space jump, Shift sprint. Gamepad and touch are supported.

## Assets

All third-party art is CC0 from Poly Haven and may be used commercially without attribution.
