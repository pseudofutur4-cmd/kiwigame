# Handoff for Codex

Artwork and animation only. Work on an art branch and change only files inside `art/`.
[art/README.md](art/README.md) still holds the frame sizes and the colour rule.

## In the game now

- `art/kiwi/` and `art/tutorial/` are integrated and unchanged.
- The run loop plays at 1.35 times its drawn speed so the feet match the ground. If you redraw it for
  about 130 px per second, tell Claude to remove this (`RUN_PACE` in `scripts/kiwi_visual.gd`).
- Left alone on the cliff, the kiwi makes a small practice hop. It borrows the `fall` frames.
- The sprite shrinks and pales in code as weight is lost. Draw the kiwi at full weight.

## Needed, in order

1. **`kick`**: the signature move. One sharp downward kick, readable in about 0.15 seconds.
2. **`jump`**: rising. It shows the standing pose today.
3. **`brake`**: wings out, straining. It shows `fall` today.
4. **Underground scenery**: the largest gap. Everything below the mist is plain shapes.
5. **Loose weight**: a smooth pale stone, 12 × 14 px. Keep it plain and unexplained.
6. **Dangers and tools**: thorns, flame jets, wisps, cinders, crumbling ledges, weak floors, door and plate.
7. **Nests and feathers**: a nest has resting and awake looks.
8. **Optional**: a `practice` animation for the hop, title lettering, a window icon, menu marker.

Items 4 to 8 need a small code hook. Claude adds it once the art exists.

## Underground

- The shaft is 640 px wide (x 0 to 640) with walls on both sides. The screen shows 720 × 405.
- Colours deepen from grey-blue (y 1600) through violet (2700) and plum (3700) to dark red (5000 and below).
  The exact values are in `scripts/depth_palette.gd`.
- Keep backgrounds quiet and low in contrast. Gold means fire that weight can put out, and pink-red means
  thorns. Use neither for decoration.
- Ledges vary in size, so tiles or stretchable edges suit them better than one painted overlay.
- Do not reuse the tutorial scenery there.

## For scenery that follows the camera

The tutorial layers shook during the leap because they updated before the camera. Any scene that reads the
camera in `_process()` needs these settings where it is placed:

- `process_priority = 100`
- `physics_interpolation_mode = Off`

Claude sets these when placing the scene.

## Worth a look

- The kiwi blends in slightly in front of the orange and red flowers on the cliff.
- The cliff's stonework fades to plain blocks while still on screen during the leap.
- The camera is zoomed in by 1.5, so it shows 480 x 270 world pixels instead of 720 x 405. Layers made for
  720 x 405 still cover it, and only their middle shows.
- Near the edge, the camera looks up to 100 px ahead of the kiwi, and the mouse can pan it up to 70 px more.
  The layers still cover the screen.

## Feather cursor

The mouse arrow is a feather. In play its stem rests in a small cup, and both swing round the end of the stem
to point away from the kiwi. In menus the cup is gone and the feather stays still, leaning up and to the
right, and its tip is what clicks. Simple shapes stand in for now. To replace them, add both files below; no
code changes are needed.

- `art/cursor/feather.png`: the feather and stem only.
- `art/cursor/cup.png`: the cup only, behind the stem on the left.
- Each is transparent, 32 x 24, one still image. They are drawn on top of each other, so keep them lined up.
- Draw the feather pointing **right**. The stem ends at pixel (6, 12), the pivot. The tip is at (24, 12).
- They are drawn at the same pixel size as the kiwi and turned in code, so please don't draw rotations.
- They need a dark outline, because they cross pale sky, deep red and cream flames.
