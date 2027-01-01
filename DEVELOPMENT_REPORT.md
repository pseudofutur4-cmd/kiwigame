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

- Turning around on the ground is quicker (2200 instead of 1100 px/s²).
- A tilted stick always gives full speed, so jumps cover the same distance on any device.
- The left stick can dive.
- A kick no longer slows a kiwi that is already rising faster.
- The run animation plays 1.35 times faster to match the ground speed.
- Streaks of air appear in long falls.
- A weak floor flashes and shakes if you land without breaking it, and throws shards when it breaks.
- Jump height, gravity, fall speeds and the cost of weight were left alone.

## 4. Tutorial and first leap

- The game begins where the title screen sits, with no loading or cut.
- Left alone on the cliff, the kiwi practises flying with a small hop. Its hitbox does not move.
- Key hints wait a moment, so players who already know never see them.
- Hints moved off the trees and have a darker outline.
- The camera looks further ahead near the edge, opening onto the valley.
- The view is 50% closer everywhere. The mouse pans it a little, and holding dive while standing looks down.
- The mouse arrow is Codex's feather, which swings round its stem to point away from the kiwi. In menus it is a still pointer.
- "Leap." appears only if the player hesitates there.
- Terrain and artwork were not changed.

## 5. Level design

- The brake feather now stands right before the only way on. 100 scripted attempts to skip it failed.
- The flame under the weak floors moved 95 px down. A diving kiwi used to meet it unseen.
- The two rooms where a wasted kick can leave you stuck now remind you, after 20 seconds, that retrying
  gives back what the nest remembers.

## 6. Writing

- A loose piece of weight: "Not the kiwi's. It fits anyway."
- The gate: "He has wings to spare, they say." then "The road ends here, for now."
- The kick hint reads more naturally.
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
| Movement, nests, camera, dangers, rooms, weight, art | 169 checks |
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
| Weak floors | 6 to 7 of 12 |
| The plunge | 5 to 7 of 12 |
| Vents | 5 of 12 |
| Jets, without waiting | 3 of 12 |

## 11. Performance

Measured on this computer at 1920 × 1080.

- Uncapped: about 580 to 760 fps. Underground was about 165 to 175 before.
- Full screen with vsync: a steady 144 fps, longest frame 13 ms, over 4 seconds on the cliff.
- 30 retries and 8 returns to the title left no nodes behind.
- Slower computers were not tested.

## 12. Known issues

**High**
- The game stops at the outer gate. The ruler, the wing quest and the ending are not built.
- Underground rooms are plain shapes beside a finished cliff. The change in style is abrupt.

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
