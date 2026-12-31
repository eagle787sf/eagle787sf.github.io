# Pip — cute poseable print-in-place robot

Pip is a kid-safe desk robot for ages 10 to 13. It prints in one piece on a Snapmaker U1, with click joints that hold a pose. No glue, screws, or assembly.

The model is parametric OpenSCAD: `pip_poseable_robot.scad`.

Printed size at `model_scale = 1.0` is about **146 x 142 x 25 mm**. It lies on its back for printing, then stands on its feet.

## Color and filament map

| STL | Toolhead | Color | What it is |
| --- | --- | --- | --- |
| `stl/pip_1_yellow.stl` | 1 | Yellow | Body, head, arms, legs, joint pins |
| `stl/pip_2_black.stl` | 2 | Black | Pupils, smile, joint caps, foot pads |
| `stl/pip_3_white.stl` | 3 | White | Eyes and belly badge |
| `stl/pip_4_red.stl` | 4 | Red | Cheeks, chest button, antenna tip |

Load those four PLA colors on the matching U1 toolheads before you slice.

## Parameters at the top of the SCAD file

- `model_scale` — overall size
- `clearance` — joint running gap, default **0.40 mm**. Do not go below **0.30 mm**
- `arm_segments` / `leg_segments` — `2` keeps elbows and knees; `1` makes one-piece limbs
- `detent_count` — pose steps around each joint, default 12
- `detent_bite` — how firmly a joint clicks. `0` makes free-swinging joints
- `part` — `preview`, `yellow`, `black`, `white`, `red`, or `all`

## Export from OpenSCAD

1. Open `pip_poseable_robot.scad` in OpenSCAD.
2. Set `part = "yellow"`. Press **F6** to render, then **File > Export > Export as STL**. Save as `pip_1_yellow.stl`.
3. Repeat with `part = "black"`, `part = "white"`, and `part = "red"`.
4. Command-line export from this folder:

```bash
openscad -D 'part="yellow"' -o stl/pip_1_yellow.stl pip_poseable_robot.scad
openscad -D 'part="black"'  -o stl/pip_2_black.stl  pip_poseable_robot.scad
openscad -D 'part="white"'  -o stl/pip_3_white.stl  pip_poseable_robot.scad
openscad -D 'part="red"'    -o stl/pip_4_red.stl    pip_poseable_robot.scad
```

Ready-made STLs are already in `stl/`.

## Import into Snapmaker Orca

1. Open Snapmaker Orca and select the **Snapmaker U1** with **0.4 mm** nozzles and the **Textured PEI Plate**.
2. Add four PLA filaments:
   - Filament 1: yellow
   - Filament 2: black
   - Filament 3: white
   - Filament 4: red
3. Select all four STL files together and drag them onto the plate.
4. When Orca asks, choose **Load as a single object with multiple parts**. Do not load them as four separate objects.
5. Leave the robot in the imported orientation: back on the plate, face up. Do not rotate it onto its feet.
6. In Process settings, switch from **Global** to **Objects**.
7. Assign filaments:
   - `pip_1_yellow` → filament 1
   - `pip_2_black` → filament 2
   - `pip_3_white` → filament 3
   - `pip_4_red` → filament 4
8. Slice and check the preview. Each joint should show a thin gap, and the prime tower should appear beside the robot.

## Recommended Snapmaker Orca settings

| Setting | Value |
| --- | --- |
| Layer height | 0.20 mm |
| First layer | 0.20 mm |
| Walls | 3 |
| Infill | 15% gyroid or grid |
| Supports | Off |
| Brim | Off, unless the first layer lifts |
| Prime tower | **On** |
| Prime tower width | 30 mm |
| Prime tower brim | 5 mm |
| Bed | Textured PEI, PLA, about 55–65 °C |

Keep the prime tower enabled. On the U1 it stabilizes each toolhead after a color change. This model is short, so the tower stays modest. After slicing, confirm Orca’s time estimate is under 3 hours.

If a joint is tight on the first print, raise `clearance` to `0.45` or lower `detent_bite` to `0.10`, then export the yellow STL again.

## First-print joint checklist

Let the print cool, then peel it off the textured PEI. Do not force a joint that has not released.

1. Hold the torso and gently turn the head left and right. It should click and then stay put.
2. Swing each arm at the shoulder. Stop if you feel grinding; do not twist past a hard stop.
3. Bend each elbow. The forearm should click through its range and hold the pose.
4. Swing each leg at the hip, then bend each knee.
5. Check that every joint moves, and that no pin has pulled out of its socket.
6. Stand Pip on its feet and pose the arms. The feet should sit flat.
7. Look at the eyes, smile, and chest button. Colors should meet cleanly, with no loose bits.
8. If a joint is fused, wait until the part is fully cool and work it gently. If it still will not move, reprint with `clearance = 0.45`.

Pip is a desk toy for ages 10 to 13. The joints are meant to be posed by hand, not yanked.
