# Cabinet Door Replacer v0.1

Experimental standalone MAXScript tool. Intended for 3ds Max 2020/2022; actual compatibility has not yet been confirmed. Save a backup before testing.

## Quick start

1. Create or import a new door design in a scratch scene.
2. Create one or more simple box doors or geometry groups to serve as existing doors. Keep the replacement design separate.
3. Run `scripts/DoorReplacer.ms` using Scripting > Run Script.
4. Click **Pick new door design** and select the replacement design.
5. Select the existing doors in the viewport and click **Load selected door(s)**.
6. Set the source and target local width and height axes (for upright X/Z doors, +X and +Z are the starting defaults).
7. Set width/height/depth offsets in **centimeters**. The default offsets of zero preserve the measured envelope of each old door. Choose anchors for alignment.
8. Click **REPLACE DOORS**. Inspect the output and use Ctrl+Z if necessary.

## Reproducible example

Create a replacement design measuring 60 x 1.8 x 80 cm (width, depth, height) and two target doors measuring 45 x 1.8 x 72 cm and 90 x 1.8 x 80 cm. Keep them upright and unrotated. Use the default center width and height anchors and front depth anchor, with zero offsets. Expected: two independently fitted replacements, original targets hidden and the source design unchanged. A target with a positive 1 cm width offset should be 1 cm wider than its original. This is an expected outcome, not a recorded runtime result.

## Manual tests

| Test | Expected | Status |
|---|---|---|
| Launch dialog | Opens without Listener errors | Pending |
| Two different target sizes | One replacement per target, correct envelope | Pending |
| Source and target rotated | Selected local axes align correctly | Pending |
| Geometry groups | Geometry included once per target | Pending |
| Width +1 cm | Width increases 1 cm | Pending |
| Front anchor | Front plane stays aligned | Pending |
| Original materials enabled | Original first mesh material copied | Pending |
| Ctrl+Z | Replacements removed, originals restored | Pending |
| Invalid dimensions | Clear failure without partial replacement | Pending |

## Limitations

- Whole-door scaling changes the proportions of decorative frames, bevels and grooves. It is best suited to plain doors or designs whose proportions may scale.
- Output is evaluated editable mesh geometry; modifier stacks are not preserved.
- Material copying uses the first mesh of the original door.
- Verify orientation, dimensions and geometry on a scratch scene. Protected-border resizing is not implemented in this standalone version.

Report your 3ds Max version, system units, source/target dimensions and actual outcome in a GitHub issue. Please use original scratch geometry, not client scenes.
