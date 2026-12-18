# P1 Storyboard: 10-minute VR run, "Simulation instead of Trial"

Status: DRAFT v0.1 for approval by Henryk (week 1). Scope: elements 1-4 of the proposal only.
Platform: Meta Quest 3, standalone, Godot 4.8 + OpenXR, hand tracking (controllers as backup). Target >= 72 fps.

## 1. Story in one line
A visitor steps into a virtual warehouse hall, watches a humanoid robot move solar panels from a pallet to a conveyor, then takes over the robot with their own hands. Colleagues follow on a monitor.

## 2. Timeline (10 minutes)

| Time | Scene | What the visitor sees / does | What the spectators see | Element |
|---|---|---|---|---|
| 0:00-0:45 | S0 Fit and calm start | Fade in on a quiet platform at the hall's edge. Guide (a staff member) confirms hands are tracked. Floating hint: "Show me your hands." | Title card, then the visitor's view | - |
| 0:45-2:15 | S1 The hall | Visitor looks around: shelves, pallets, hand trucks, daylight through roof windows. A short voice or text label: "This is your hall." Walk by teleport, or just look around from a fixed spot (decision D3). | Same view | 1 |
| 2:15-4:15 | S2 Robot at work | Humanoid walks to a pallet of solar panels, picks one, places it on the conveyor, repeats. Conveyor carries panels away. Fixed layout, same each run. Visitor stands beside the cell at a safe distance. | Same view, plus a counter: panels moved | 2 |
| 4:15-4:45 | S3 Handover | Robot pauses, turns to the visitor. Prompt: "Your turn. Raise your hands." Visitor's hands are mirrored by two ghost hands. | Prompt text | 3 |
| 4:45-8:15 | S4 Take over | The robot's hands follow the visitor's hands. Visitor reaches to a panel, closes the hand to grasp (grasp assist snaps the panel to the robot hand), moves it, opens the hand over the conveyor. Goal: 3 panels. Counter and soft success sound per panel. | Visitor's view, plus a second panel with the visitor's score | 3, 4 |
| 8:15-9:15 | S5 Calm exit | Robot returns to its own control (autonomous again), light dims, scene slows. No forced camera movement. | Summary: panels moved, time | - |
| 9:15-10:00 | S6 Wrap-up | Headset off. Staff hands over to the slides (P6: trial vs. simulation, payback). Reset button restores the scene in under 10 s. | Reset screen | 4 |

## 3. Interaction design
- **Input:** Quest hand tracking. Pinch = grasp. Controllers work the same way (trigger = grasp) as backup in meeting rooms with bad lighting.
- **Robot control:** only the hands and arms are mapped (wrist position and rotation to the robot's end effectors, inverse kinematics for the arms). The body and walking stay automatic.
- **Grasp assist:** a panel within about 10 cm of the robot hand and a closed hand = panel attaches. Open hand = release. This keeps the task forgiving.
- **Reach limits:** if the visitor reaches beyond what the robot can, the ghost hand stays at the limit and turns amber.
- **Failure handling:** a dropped panel respawns on the pallet. No damage, no penalty (this seeds the later "mistakes cost nothing" element 7).
- **Guide control:** one button (controller or a spectator-side key) resets the scene; a second skips to S4 for repeat visitors.

## 4. Comfort rules (motion sickness)
- No artificial camera movement, ever. Visitor moves by real steps or by teleport. Walking happens only to the robot.
- 72 fps minimum; check the frame rate in every weekly build.
- Fade on scene changes, 0.3 s.
- Horizon stays level; hall is well lit, no flicker.
- Seated or standing both work; play space of 2 m x 2 m is enough.
- First-user test every Friday from week 3.

## 5. Spectator view (P5)
Headset view cast to a laptop or room screen (Quest cast / USB-C link, annex A item H4). Overlay: panel counter and timer. A reset key for the guide. Decision D4 covers whether a separate third-person camera is worth it (not in POC unless cheap).

## 6. Style frame (to approve in week 1)
- **Look:** clean, bright, slightly stylised industrial hall. Neutral grey concrete, white shelves, blue-and-orange safety markings, warm daylight. Readable at Quest resolution, not photoreal.
- **Robot:** the best asset in the scene. Light grey body, one accent colour matching the campaign, visible hands, clear joints.
- **Panels:** dark blue, glossy, with a visible light reflection, so they read from 3 m away.
- **UI:** minimal floating text, large (at least 5 cm tall at 1 m), white on a dark translucent panel, one language for the POC (decision D5).
- **Deliverable for approval:** three mock images (hall wide shot, robot closeup, handover moment) from the purchased asset packs (annex A H5 to H7).

## 7. Success criteria for the POC (draft)
1. 10 first-time visitors finish S1-S4 without staff help beyond the intro.
2. At least 8 of 10 place 3 panels in S4.
3. Frame rate stays at 72 fps in all scenes; no reported motion sickness.
4. Reset to start in under 10 s.
5. Colleagues can follow the run on the monitor and name what is happening.

## 8. Decisions needed from Henryk
| # | Question | Our suggestion |
|---|---|---|
| D1 | Is the solar-module task the right first scene for the target customers? | Yes for POC; scene is swappable later |
| D2 | Is a 10-minute run right, or should the hands-on part be shorter? | Keep 10 min; S4 can shrink to 2 min |
| D3 | Visitor moves by teleport or stands still? | Stand still at first, teleport only if the hall feels cramped |
| D4 | Spectator view: headset mirror only, or extra camera? | Mirror only |
| D5 | Language of on-screen text: English or German? | English, German later |
| D6 | Branding: campaign logo and colours in the hall? | Logo on one wall and the robot accent colour |

## 9. Assumptions (please correct)
- One visitor at a time; spectators only watch.
- Layout fixed: one pallet, one conveyor, one robot.
- Robot model is a bought rigged character (H7); final model chosen with Henryk in week 1.
- Everything runs offline on the headset, except the cast to the screen.
