# VR Demonstrator POC: "Simulation instead of Trial"

Godot 4.8 + OpenXR project for Meta Quest 3. A visitor stands in a virtual warehouse, watches a
humanoid move solar panels from a pallet to a conveyor, then takes over the robot's hands.
Source proposal: `../Requisimus-POC-Proposal-Humanoid-VR-Demonstrator_v1_VR-first.pdf` (not in git, confidential).

## Status (as of the last commit)

| Package | What | State |
|---|---|---|
| P1 | Storyboard, 10-minute run | Draft v0.1, awaiting Henryk's approval: `docs/storyboard.md` |
| P2 | Virtual hall | Grey-box only (primitives). Licensed asset packs not yet bought or imported |
| P3 | Robot pick-and-place | Procedural placeholder humanoid with IK; autonomous cycle works. Rigged model (annex A H7) not yet imported |
| P4 | Gesture control | First-person takeover, hand mapping, grasp assist, 3-panel goal. Verified only with scripted hands |
| P5 | Spectator view | Wall scoreboard, desktop HUD, reset and skip controls |
| P6 | Campaign slides | Two slides in a separate Claude artifact (not in this repo) |
| P7 | Comfort, endurance, handover | Test plan written: `docs/test-plan.md`. No headset tests run yet |

**Nothing has been run on a Quest 3 yet.** Everything so far was checked headless on a PC: no
errors, state machine completes. Hand tracking, frame rate, comfort and the Android build are untested.

## Run

```
godot --editor --path .                  # open in the editor
godot --path .                           # desktop mode (fly camera, no headset)
godot --path . -- --sim-hands            # desktop demo: scripted visitor hands do the takeover
godot --headless --fixed-fps 60 --path . --quit-after 3000 -- --sim-hands   # headless smoke test
```

Godot 4.8 stable (standard build). Installed outside the repo in `~/.local/opt/godot`.
For Quest builds you still need the Android export templates, Android SDK and a JDK that Godot accepts.

## Build for Quest 3 (Android)

Toolchain installed on this PC (user directory, no sudo): JDK 17, Android SDK (platform 36,
build-tools 36.1.0, NDK 29.0.14206865, CMake 3.22.1), Godot 4.8 export templates, Meta OpenXR vendors
plugin 5.2.1 (`addons/`, not in git). `tools/setup_android.sh` repeats this on another machine
(written from the manual steps; not yet run as one script).

```
export JAVA_HOME=~/.local/opt/jdk-17 ANDROID_HOME=~/Android/Sdk PATH=~/.local/opt/jdk-17/bin:$PATH
godot --headless --path . --export-debug "Quest 3" build/vr-demo-debug.apk   # about 1 min, ~79 MB
~/Android/Sdk/platform-tools/adb install -r build/vr-demo-debug.apk          # headset in developer mode
```

Preset: `export_presets.cfg` (package `com.requisimus.vrdemo`, arm64, Gradle build, OpenXR, Meta plugin).
Status: the debug APK builds. It has **not been installed on a headset**. Open check: the APK's manifest
does not list a Meta hand-tracking feature, so confirm hand tracking on the device and fix the
`meta_xr_features/*` options in the preset if it is missing. Two harmless log lines appear on export
("EditorSettings not instantiated", "KhronosEditorExportPlugin::_get_name").

## Controls

| Action | Desktop | Quest |
|---|---|---|
| Look / move (no headset) | Hold right mouse; W A S D, Q E, Shift, Ctrl, wheel | - |
| Grasp | - | Pinch (hand tracking) or trigger (controller) |
| Raise hands to start the takeover | Enter | Raise both hands above chest for 0.6 s |
| Offer the handover | T | - |
| Skip to the takeover (guide) | K | Right B button |
| Reset the scene (guide) | R | Hold left menu button 1.5 s |
| Hide the HUD | H | - |

## Layout

```
project.godot        OpenXR on, Mobile renderer, dynamic foveation
scenes/main.tscn     XR origin, camera, two hand controllers, hall
tools/setup_android.sh       reproduces the Android toolchain
export_presets.cfg           Quest 3 export preset
scripts/main.gd              entry: OpenXR or desktop fallback, wires everything
scripts/hall.gd              P2 grey-box hall, work cell, markers (PickPoint, DropPoint)
scripts/robot.gd             P3 humanoid, IK, autonomous cycle, hold/release API
scripts/gesture_control.gd   P4 handover, embodiment, grasp assist, score
scripts/hand_sources.gd      XR hand/controller input and the scripted test hands
scripts/spectator.gd         P5 scoreboard, HUD, guide controls
scripts/fly_camera.gd        desktop-only camera
docs/storyboard.md           P1
docs/test-plan.md            P7
docs/guide-sheet.md          one-page guide for the person running the demo
assets/                      empty until the licensed packs are imported
```

## Known limits and next steps
- All geometry is placeholder. Swap in the asset packs (H5 shelves and pallets, H6 conveyor, H7 robot) and re-check the frame rate.
- Replacing the robot model means mapping `hand_l` / `hand_r` to its rig; the rest of the logic stays.
- The Quest hand-tracking path (`XRHands` in `hand_sources.gd`) and the left-menu / B guide buttons are unproven on hardware.
- The scoreboard sits about 17 m from the visitor spot: check legibility in the headset.
- Walking is not implemented for the visitor: they stand at one spot, and the robot is reached by embodiment.
