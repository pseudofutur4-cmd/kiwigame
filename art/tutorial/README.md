# Tutorial cliff

This optional scene fits the opening path in `scenes/world.tscn` from the starting wall to the leap. The game continues to own all solids, triggers, controls, dialogue, footprints and the kiwi.

## Connecting the artwork

1. Keep this folder at `res://art/tutorial/`. Import in Godot 4.8.
2. Instance `tutorial.tscn` under `World`, directly after `Terrain` and before `Whispers`, `DustTracks` and `Kiwi`. Leave its position at (0, 0), scale at (1, 1) and z index at 0.
3. Run the existing world. Check the starting step, the dip and the cliff lip. Removing this instance restores the original visuals.

The scene uses nearest sampling. The camera moves the dawn, cloud, mountain and valley layers at different speeds. Five birds cross the sky even while the camera is stationary. They use independent wingbeat timing, glides and changes in altitude. Two brief leaf gusts pass every 13 seconds. The gusts have no collision or force. The stone overlay fades first during the leap. The scene hides once the camera centre reaches y = 380.

## Editing in Aseprite

The first four source files hold one named layer per PNG. Keep the original bounds when exporting. The scene positions the layers, so the stacked source view is not a camera preview. The final two files contain individual frames.

| Source | Layer and PNG size |
| --- | --- |
| cliff | meadow and clifftop, each 1952 × 800 |
| horizon | dawn 800 × 480, clouds 1120 × 300, ranges 1152 × 480, valley 1440 × 480 |
| air | birds 160 × 48, breeze 192 × 32 |
| ground_tiles | 128 × 64 with 32 tiles of 16 × 16 |
| trees | Six 320 × 272 frames. Arch, Sapling and Windswept appear along the trail. Copper, Willow and Spire are spare variants. |
| flight | Three eight-frame sequences at 20 × 16. Export all frames in eight columns without trimming or padding to replace birds.png. |

The tree library is for editing. The scene draws the first three trees as part of meadow.png. The five forest ridges are painted into valley.png. If updating an earlier version, replace tutorial.gd and birds.png together. The script divides the atlas into eight columns and three rows.

The cliff layers start at world (−1240, −400). The top four pixels of each walkable edge carry the existing footprints. If the terrain changes, adjust the art to match. The loose tile atlas is for future edits. The scene uses the full cliff overlay to preserve the original off-grid steps.
