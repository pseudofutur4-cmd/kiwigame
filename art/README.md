# Art guide

Put all art in `art/`. Movement, hitboxes and scenes live elsewhere and do not
need to change.

## Style

- Pixel art, drawn at 1 art pixel = 1 game pixel. The view is 720 x 405.
- The world darkens with depth: pale morning, grey, violet, then deep red.
  The kiwi must read clearly against all of them.
- Original designs only.

## Kiwi

Save a Godot `SpriteFrames` resource at `art/kiwi/kiwi_frames.tres`. The game
picks it up by itself. Until then it draws simple shapes.

- Frames are 32 x 32, facing **right**. The game flips them.
- Feet touch the **bottom edge**, centred on x = 16.
- The hitbox is 12 wide and 14 tall, up from the bottom centre. Keep the body
  close to that. The beak and wings may stick out.
- The game already adds squash, stretch and dust. It also draws three small marks
  about 31 px above the feet, so keep the top rows of the frame clear.

| Animation | When | Loop | Frames |
|---|---|---|---|
| `idle` | standing | yes | 4 |
| `run` | running, 130 px/s | yes | 6 |
| `jump` | rising | no | 2 |
| `fall` | falling | yes | 2 |
| `brake` | small wings beat hard to slow a fall, 0.7 s at most | yes | 3 |
| `kick` | strong downward kick in mid-air, 0.15 s | no | 2 |

Frame counts are suggestions. Missing animations fall back to a similar one, so
`idle` alone is enough to start.

## World pieces

These still draw themselves as shapes and will be connected once art exists.
Sizes are in pixels.

| Piece | Size | Notes |
|---|---|---|
| Ground | 16 x 16 tiles | some tops have a 4 px layer of dust |
| Thorns | 10 wide, 14 tall, repeats sideways | **never gold**; always hurts |
| Crumbling ledge | 50 to 60 wide, 16 tall | cracked; needs a shaking look |
| Flame jet | 24 to 80 wide, 110 to 140 tall; also flat, 16 tall | gold; off, warning, on, choked |
| Wisp | 16 x 16 | gold |
| Cinder | 18 x 18 | gold rim, dark core |
| Weight | 12 x 14, stands on its base | a smooth, pale, plain stone; keep it ambiguous |
| Weak floor | 100 wide, 16 tall | looks breakable; whole and broken |
| Plate | 36 x 5 | steel blue; up and pressed |
| Door | 16 wide, 216 tall, repeats downward | same blue as its plate; shut and open |
| Wind | any size | faint streaks, readable on dark red |
| Feather | 10 x 24 | cream |
| Nest | 18 x 10 | resting and awake |
| Gate | 44 x 52 | closed |

**Colour rule:** gold means a kicked weight puts it out. Nothing else dangerous may
be gold.
