# Handoff for Codex

Artwork and animation only. Work on an art branch and change only files inside `art/`.
[art/README.md](art/README.md) still holds the frame sizes and the colour rule.

## In the game now

- `art/kiwi/`, `art/tutorial/`, `art/hollow/` and `art/fonts/` are integrated and unchanged.
- The run loop plays at 1.62 times its drawn speed so the feet match the ground. If you redraw it for
  about 156 px per second, tell Claude to remove this (`RUN_PACE` in `scripts/kiwi_visual.gd`).
- Left alone on the cliff, the kiwi makes a small practice hop. It borrows the `fall` frames.
- The sprite shrinks and pales in code as weight is lost. Draw the kiwi at full weight.

## Needed, in order

**First: two damaged letters in Quill, in both sizes.** See "Quill fonts" below.

1. **`kick`**: the signature move, now an aimed dash. The kiwi kicks a stone away and shoots up to 60 degrees to
   either side of straight up, never down. Readable in about 0.15 seconds. Draw it going up and to the right.
2. **`jump`**: rising. It shows the standing pose today.
3. **`brake`**: wings out, straining. It shows `fall` today.
4. **Underground scenery**: the Hollow is in. The violet, plum and ember rooms, and every ledge, are still plain.
5. **Loose weight**: a smooth pale stone, 12 × 14 px. Keep it plain and unexplained.
6. **Dangers and tools**: thorns, flame jets, wisps, cinders, crumbling ledges, weak floors, door and plate.
7. **Nests and feathers**: a nest has resting and awake looks.
8. **Optional**: a `practice` animation for the hop, a window icon, menu marker.

Items 4 to 8 need a small code hook. Claude adds it once the art exists.

`kick`, `jump` and `brake` are already on your `art/descent-studio` branch. They are not in the game yet, because
only the Hollow was handed over. `brake` is now called the glide in game.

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

## Quill fonts

- The lowercase **f** is garbled, and the capital **P** has stray pixels under its stem. In the picture files the
  two letters run into each other.
- Your files are unchanged. For Quill Text, the game draws a plain stand-in for both letters in memory
  (`scripts/quill.gd`), and stops by itself once the files are mended. Quill Display has no stand-in, because no
  heading uses either letter yet.
- Please also check the lowercase **x**, which reads a little like a star.
- Quill Text has one-pixel edges added by the game, because hints must be readable over bright sky.
- Display is only crisp at 44 px, so every menu heading is that size.

## The Hollow

- It is drawn at the world's own pixel size, so its pixels match the kiwi's. The 480 x 270 view shows the middle,
  and the other 120 px at each side and 67 px above and below are what parallax moves through.
- Sideways parallax is Mist 0.03, Lake 0.1, Falls 0.13 and Rim 0.4. The rim moves most, or it would never be seen.
- Up and down, the view sinks slowly from the ceiling to the lake over the whole region.
- It appears inside the white mist, and fades to violet between y 2300 and 2800.
- The moving water, glints and dust are small marks drawn over the paintings. They stop with reduced motion.
- For the next region, paintings with the same size and layers will fit straight in. If you can, make them taller
  than 405 px: long falls have very little picture to move through.

## Feather cursor

Dawn is in place at `art/cursor/`, unchanged (it replaced Slipstream at the user's request). Nothing more is needed. If it is ever redrawn:

- One transparent image, 48 x 32, pointing right, with the stem's end at (8, 16).
- The feather and the cup must not touch, not even at a corner. Menus show the feather alone, so the game
  separates the two when it loads the image.
- In menus the feather stays still, leaning up and to the right, and its tip is what clicks.
- It is drawn at scale 1, not 1.5, because a smaller cursor was asked for after the first notes.
- Each pixel is enlarged before turning and then smoothed, which stops slanted edges from crawling.
