# P7 Test plan: comfort, frame rate, endurance, handover

Status: DRAFT v0.1. Nothing below has been run on a headset yet. Owner: requisimus test engineer.
Device: Meta Quest 3 (512 GB), standalone, with the battery head strap (annex A H1, H2).
Build under test: `main` at the commit recorded in each test record.
Pass limits come from the proposal (section 7: at least 72 fps, no motion sickness, hand tracking reliable in a meeting room) and the storyboard success criteria (section 7). Limits marked (proposed) are our suggestions, to be agreed.

## 0. Before the first test (setup gates)
| # | Check | Pass |
|---|---|---|
| G1 | Android SDK, JDK and Godot export templates installed; APK builds | Build succeeds |
| G2 | APK installs on the Quest 3 and starts in OpenXR mode (log shows "OpenXR active") | Starts, no crash |
| G3 | Hand tracking enabled in the headset settings and in the project (OpenXR hand tracking extension) | Hands visible as tracked in the app |
| G4 | Laptop check from annex A (graphics card) before kick-off, only needed for editing | Editor runs the scene |

## 1. Frame rate and performance
Method: Quest developer tools (OVR Metrics Tool) or Godot's HUD FPS (the desktop HUD does not show in the headset), a 10-minute full run per row.
| # | Test | Pass |
|---|---|---|
| P1 | Hall only, visitor spot, looking at each wall | 72 fps, no drops below 72 for more than 1 s |
| P2 | Robot autonomous cycle in view | 72 fps |
| P3 | Takeover, both hands moving, panels grabbed | 72 fps |
| P4 | Full 10-minute run, three repeats | No frame below 60; average 72 (proposed) |
| P5 | After each asset-pack import (H5 to H7) | Repeat P1 to P3 before accepting the asset |
| P6 | GPU and CPU level and headset temperature at minute 10 | No thermal warning |
Record: average fps, minimum fps, dropped-frame count, GPU level.
If it fails: reduce draw calls (merge static meshes), light count (5 roof lights now), shadow quality; keep foveation on.

## 2. Comfort (motion sickness)
Method: first-user sessions every Friday from week 3 (storyboard section 4). Five new people per session where possible, not the developers. Ask afterwards: 0 (none) to 4 (severe) for nausea, dizziness, eye strain. Offer a break at any time.
| # | Test | Pass |
|---|---|---|
| C1 | No camera movement except the two faded jumps (into and out of the robot's view) | Confirmed by code review and by a tester watching |
| C2 | Takeover jump (S3 to S4): view starts level, aligned with the robot's facing | No tester reports disorientation of 2 or more |
| C3 | Robot arms follow the visitor's hands without visible lag | Lag under about 100 ms felt as "natural" (proposed) |
| C4 | Visitor sees no body parts clipping through the camera (head and torso are hidden in S4) | None reported |
| C5 | Total run, seated and standing | Average score 1 or lower, nobody above 2 (proposed) |
Open risk: the first-person view puts the visitor's head at the robot's head height. Tall and short visitors may be off by some centimetres; check with at least one person under 1.60 m and one over 1.90 m.

## 3. Hand tracking and gesture control
| # | Test | Pass |
|---|---|---|
| H1 | Pinch detected and released reliably (thresholds 2.5 cm on, 4 cm off) | 9 of 10 grabs succeed on the first try (proposed) |
| H2 | Tracking in the lighting of a real meeting room: daylight, lamps, dim light | Works in all three, or the controllers are used as backup |
| H3 | Controller backup: trigger grasps, same flow | Full takeover completes with controllers only |
| H4 | Reach: visitor reaches beyond the robot's arm length | Robot hand stops at its limit, no jitter or flying panels |
| H5 | Panel dropped away from the belt | Slides back to the supply table, no stuck state |
| H6 | Both hands grab different panels at once | No lost panel, no crash |
| H7 | Hands leave the tracking area during a grab | Panel drops safely (treated as release) |
| H8 | Raise-hands gesture start: false starts and misses | No false start in 5 min of waiting; starts within 2 s when meant |
| H9 | Left-handed and right-handed visitors | Both complete 3 panels |
Open item: confirm the grasp radius (10 cm) and the 0.6 s raise time with real users.

## 4. Robot behaviour and logic
| # | Test | Pass |
|---|---|---|
| R1 | Autonomous cycle, 30 minutes | Same result every cycle: panel picked, placed, counted |
| R2 | Pallet empty: refill | Refills without a gap |
| R3 | Handover requested mid-cycle | Robot finishes the carried panel, then stops |
| R4 | Skip (K or right B) from autonomous and from the prompt | Goes straight to the takeover |
| R5 | Reset (R or left menu held 1.5 s) from every state | Back to start, counters at 0, under 10 s on the headset |
| R6 | Reset by accident during the takeover | Safe: no stuck state; visitor view returns to the start spot |
Already checked headless on a PC (no headset): R1 to R5 logic runs without script errors. Needs re-check on the device.

## 5. Endurance
| # | Test | Pass |
|---|---|---|
| E1 | Run the autonomous cycle for 4 hours with the headset on a stand | No crash, no memory growth (check the app's memory at 0 h and 4 h), no slowdown |
| E2 | 20 full runs back to back with resets | Each run behaves the same; no leftover panels or props |
| E3 | Headset battery: with the battery head strap, continuous use | At least 3 hours (proposed); record the actual time |
| E4 | Headset sleep and wake during a run | Resumes or restarts cleanly |
| E5 | Wi-Fi off, headset standalone | Works fully (the cast to the screen may need Wi-Fi) |
Known gap: panels pushed onto the belt are freed at the end of it, but this has not been checked for a long run. Watch object count in E1.

## 6. Spectator view and guide
| # | Test | Pass |
|---|---|---|
| S1 | Cast the headset view to a laptop or room screen (Meta cast, or the USB-C link cable, annex A H4) | Picture visible, delay acceptable to the guide |
| S2 | Wall scoreboard legible in the headset and in the cast | Readable from the visitor spot |
| S3 | The in-room audience can follow what is happening | 4 of 5 colleagues can say what the visitor is doing (storyboard criterion 5) |
| S4 | Guide uses reset and skip without help from the developer | Done after reading the guide sheet only |

## 7. First-user acceptance (storyboard section 7)
Ten first-time visitors, staff explain only the intro.
| Criterion | Pass |
|---|---|
| Finish S1 to S4 without help beyond the intro | 10 of 10 |
| Place 3 panels in S4 | At least 8 of 10 |
| Frame rate (section 1) | 72 fps in all scenes |
| Reported motion sickness | None above 2 |
| Reset to start | Under 10 s |
| Spectators can follow the run | Yes |

## 8. Handover package (week 7)
- [ ] Source on `main`, tagged; README current.
- [ ] APK and build instructions (Android SDK, JDK, templates, versions used).
- [ ] Guide sheet, one page: switching on, putting the headset on, hands vs controllers, reset, skip, what to do when tracking is lost, charging.
- [ ] Known issues list from sections 1 to 6.
- [ ] Asset licence list (annex A H5 to H7) with the purchase confirmations.
- [ ] Demo recorded on video as a fallback.
- [ ] Hardware inventory against annex A (H1 to H4) after the demo.

## 9. Test record template
```
Date / tester / build commit:
Test id:
Result (pass / fail / blocked):
Measured value:
Notes, screenshot or log:
```
Keep records in `docs/test-records/` (create when the first test is run).
