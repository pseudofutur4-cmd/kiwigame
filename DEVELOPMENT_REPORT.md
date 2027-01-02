# Development report

Branch `dev/polish-pass`, 1 January 2027. Nothing was merged into `main` or published.
This file is public, so it leaves out story spoilers.

## 1. Summary

The game now opens on a title screen, saves progress, pauses, and supports controllers and
remapped keys. A scripted player can finish it in one unbroken run from the title to the king's
gate. The opening has better framing and hint timing. Underground rooms draw over three times faster.

This is a build to review, not a finished game. It ends at the outer gate, the underground still
uses plain shapes, there is no sound, and **no person has judged how it feels yet**.

## 2. Completed improvements

- Title, pause, settings and controls pages
- Saving and continuing, with a spare copy
- Crisper movement and clearer feedback
- A livelier cliff and a wider view at its edge
- Fairer placement of one flame and one feather
- Three new test scenes or parts: menus, random play, and a full journey

## 3. Movement and weight

Speeds and gravity were raised together on 2 January 2027, so jumps keep their shape but play about 20% faster.

- **Aimed dash.** In the air, E, left click or B kicks a piece of weight away and throws the kiwi toward the
  cursor. It stays within 60 degrees of straight up, so it never goes down. The piece flies the opposite way.
  A faint arc and an arrow show where it will go.
- On a controller the right stick aims, then the left. With no mouse used yet, the held direction does.
- **Speed is kept.** Steer along a dash and it fades slowly. Jump the moment you land and it carries on.
  Gliding stretches it further.
- A kick pressed just before leaving the ground, or during a dash, still counts.
- **The dive is gone.** Gliding is the only move that changes a fall. S now only looks down while standing.
- Weak floors break under a whole kiwi with any real drop, since there is no dive.
- Sharper starts, stops and turns. Retries take 0.2 seconds instead of 0.3.
- Fire, embers and crumbling ledges keep the new pace too.
- A tilted stick always gives full speed, so jumps cover the same distance on any device.
- A weak floor flashes and shakes if you land without breaking it, and throws shards when it breaks.

## 4. Tutorial and first leap

- The game begins where the title screen sits, with no loading or cut.
- Left alone on the cliff, the kiwi practises flying with a small hop. Its hitbox does not move.
- Key hints wait a moment, so players who already know never see them.
- Hints moved off the trees and have a darker outline.
- The camera looks further ahead near the edge, opening onto the valley.
- The view is 50% closer everywhere. The mouse pans it a little, and holding S while standing looks down.
- The mouse arrow is Codex's feather, which swings round its stem to point away from the kiwi. In menus it is a still pointer.
- "Leap." appears only if the player hesitates there.
- Terrain and artwork were not changed.

## 4b. Fonts and the Hollow

- Codex's Quill fonts are used in every menu and hint. Two damaged letters have stand-ins; see the Codex notes.
- Codex's Hollow fills the first underground rooms. It appears inside the mist and fades to violet by y 2800.
- No edge or backward step showed in a filmed fall at 1440 x 810 and 1920 x 1080. It costs under 0.2 ms a frame.

## 5. Level design

- The brake feather now stands right before the only way on. 100 scripted attempts to skip it failed.
- The flame under the weak floors moved 95 px down. A diving kiwi used to meet it unseen.
- The two rooms where a wasted kick can leave you stuck now remind you, after 20 seconds, that retrying
  gives back what the nest remembers.

## 6. Writing

- A loose piece of weight: "Not the kiwi's. It fits anyway."
- The gate: "He has wings to spare, they say." then "The road ends here, for now."
- The kick hint says which way it throws you. The two dive hints lost their key.
- The ruler's decision is untouched.

## 7. Menus and settings

- Title: begin or continue, begin again (asks first), settings, leave
- Pause: Esc or Start. Leaving the window also pauses.
- Settings: window or full screen, even pixels, screen shake, reduced motion, controls
- Remapping swaps keys instead of leaving an action without one.
- No volume control, because there is no sound.

## 8. Bugs found and fixed

| Bug | Effect |
| --- | --- |
| No controller button for "yes" in menus | Controller players could not have started the new title screen |
| Weight marks missing until the first kick | New players could not see what they carried |
| Retry briefly showed the wrong weight | The kiwi flashed full size |
| Walls drawn as hundreds of separate shapes | Frame rate fell by about two thirds underground |
| Last line at the gate out of range | It never appeared |
| Hints named fixed keys | Wrong for controllers and remapped keys |

## 9. Automated tests

All pass on the final code.

| Test | Result |
| --- | --- |
| Movement, dash, nests, camera, dangers, rooms, weight, art, fonts, the Hollow | 198 checks |
| Menus, saving, damaged saves, remapping, controller, mouse | 85 checks |
| Random play from all 22 nests | 14 runs in all, 4 of them on near-final code. None got stuck or left the world |
| Movement, route and weight at 30, 144 and 240 fps | Pass |

Run them with:

```
Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . res://tests/playthrough.tscn
Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . res://tests/menus.tscn
Godot_v4.8-stable_win64_console.exe --headless --fixed-fps 60 --path . res://tests/wander.tscn -- 1
```

Test saves go to separate folders, never to the player's own files.

## 10. Unbroken playthroughs

The journey starts at the title and carries one body of weight to the gate, retrying after mistakes.
It was run at several starting delays and finished each time with 1 or 2 retries on the final layout.
Earlier runs failed in the cinder room. The cause was the scripted player's fixed timing, not the game,
so it now watches the cinders before moving.

Share of scripted tries that succeed, as a rough difficulty guide:

| Room | Wins |
| --- | --- |
| Most rooms | 12 of 12 |
| Weak floors | 7 to 8 of 12 |
| The plunge | 4 to 8 of 12 |
| Vents | 7 of 12 |
| Jets, without waiting | 2 of 12 |

## 11. Performance

Measured on this computer at 1920 × 1080.

- Uncapped: about 580 to 760 fps. Underground was about 165 to 175 before.
- Full screen with vsync: a steady 144 fps, longest frame 13 ms, over 4 seconds on the cliff.
- 30 retries and 8 returns to the title left no nodes behind.
- Slower computers were not tested.

## 12. Known issues

**High**
- The game stops at the outer gate. The ruler, the wing quest and the ending are not built.
- Below the Hollow, and on every ledge, the underground is still plain shapes.

**Medium**
- No sound or music.
- Jump and kick show the standing pose until those animations exist.
- If a save cannot be written, for example on a full disk, the player is not told.

**Low**
- The window uses Godot's default icon.
- "Fill the screen" scales pixels unevenly at 1080p. "Even pixels" fixes this with a border.
- A release must include Godot's licence text.

## 13. Not verified

- How movement, difficulty and the leap feel to a person
- A physical controller (controller input was simulated)
- Keyboard layouts other than this computer's
- Other computers, other screens, or a standalone `.exe`

## 14. Decisions made independently

- The title screen uses the cliff itself, with plain lettering as a placeholder.
- "Begin again" keeps the old save until the first new nest is reached.
- Progress saves at nests and feathers only. Quitting on the cliff starts the cliff again.
- Menu wording stays in the game's voice ("go on", "leave").
- No new rooms were added, so the existing ones could be finished first.

## 15. Assets needed from Codex

See [CODEX_HANDOFF.md](CODEX_HANDOFF.md). Most urgent: kick and jump animations, then underground art.

## 16. Recommended next steps

1. Play it through and note where it feels slow, unfair or dull.
2. Underground art, starting with the first landing.
3. Tune the rooms from your notes.
4. Sound.
5. The gate and what lies past it.

## 17. Branch and commits

`dev/polish-pass`, from `main` at `ac94d72`:

- `a953ff1` Title, pause, settings, remapping and saved progress
- `662d19b` Weight marks at once, walls in one pass
- `a4787ce` The journey test and what it found
- The commit holding this report: late hints and documents

## 18. Launching and reviewing

Double-click `builds/Play Kiwi.bat`. It is a local package, not in Git, and uses the Godot program in the
project folder. A standalone `.exe` needs Godot's export templates, which are not installed.

Or run the project directly:

```
Godot_v4.8-stable_win64.exe --path .
```

If Godot is open, reload the project first. Your save and settings are in
`%APPDATA%\Godot\app_userdata\Kiwi`. To review from the start, choose "begin again".

Please look at: the camera at the cliff edge, the kiwi's practice hop, turning on the ground, the weak
floors, and whether the plunge feels fair.
