# The chronicle

What appeared in Keeper and when. Hours are counted from the first message, breaks included. The plan, the rules of the game and the
pictures of the intended look were ready before that.

| Hour | What appeared |
|---:|---|
| 0:12 | The rules of the game, the first tests, free CC0 materials |
| 0:21 | The sea, the sky and the fog |
| 0:32 | The lighthouse, the platform and the harpoon |
| 0:57 | Walking, shooting, the first finds, the lamp, the menu and the first run in which the game plays itself |
| 1:05 | Sound and four music tracks |
| **1:33** | **First playable build. I play it for ten minutes and answer five questions** |
| 2:40 | Lighter rooms, darker nights, an older lens |
| 2:50 | Zoom, a faster winch, four levels of graphics and MetalFX |
| 3:27 | The workbench, 85 upgrades, the journal and an economy checked by simulation |
| 4:01 | The fishing rod, 25 kinds of fish, nets, the lift and the rifle |
| 4:10 | Models for all 100 finds |
| 4:41 | 15 monsters with their own movement and voices |
| 5:03 | All the weather and the rare events |
| 5:11 | Light shadows: 45% less geometry in a frame |
| 6:01 | Ranks, achievements, records and 75 finishes |
| 9:33 | Music for special moments, a full check with real key presses |
| **9:43** | **Version 1.0** |
| 11:28 | Round 1: almost half the graphics work per frame, new picture settings, no more flickering walls |
| 13:43 | Round 2: the rod, the light harpoon, steady 60 frames in every activity |
| 16:16 | Round 3: new monster voices, English, nothing hangs in the air |
| 18:35 | Round 4: calmer night water, no more hitches, prices balanced for 60 hours |
| 19:37 | Round 5: hints appear once, the progress page, a new workbench, menu and journal |
| 20:16 | Round 6: every record and achievement checked by an honest hunt |
| 21:01 | Round 7: new sounds of buttons and purchases |
| 23:26 | Weather changes smoothly, rare events come on time |
| **23:30** | **Every kind of weather appears equally often. The game is finished** |

## Three problems worth telling

**A white flash in the sky.** When the weather changed, the sky turned white for a single frame. The engine does that whenever volumetric
fog is switched on or off. A script switched the fog 20 times and caught 20 white frames. Now the sky is gently detached from the fog
first, and only then is the fog switched: 0 of 20.

**Hitches on first appearance.** The first time a barrel, a fish or a monster appeared, the picture stumbled. Now everything the game can
show is prepared behind the title screen, and saving happens in the background. The longest pause became 92% shorter.

**Weather that forgot itself.** Snow could stay away for a whole evening, and a new request could cut the previous change in half. Weather
that has not been seen for a while now pulls harder, and a new change waits for the current one to end. In 1,170 simulated evenings of two
hours, all seven kinds appeared in 1,169.
