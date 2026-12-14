# Abdullah Star 3D Toolkit

A toolkit for cabinet modeling and interior design in Autodesk 3ds Max, intended to reduce repetitive work through readable MAXScript tools.

**Status: alpha, v0.1.0-alpha.** Initial operation confirmed by the maintainer; detailed compatibility testing is pending.

## Striped Door Generator (v0.2)

Generate vertical ribbed/fluted cabinet fronts as geometry using the dimensions and local orientation of selected doors or cabinet bodies.

- Fixed strip width, groove width and groove depth in millimetres.
- Symmetric edge margins and pattern calculation before generating geometry.
- Existing-front and cabinet-body modes with configurable clearances.
- Optional original material copying and hiding of original fronts.
- Editable UVW mapping and batch undo.

## Installation

1. Download or clone the repository.
2. Open a backup or disposable scene in 3ds Max.
3. Choose **Scripting > Run Script**, then open `scripts/StripedDoorGenerator.ms`.
4. Select one or more doors and click **Load selected objects**.
5. Choose target mode and local width/height axes. For an upright X/Z door, start with +X and +Z. Choose the appropriate front direction.
6. Set strip, groove and depth values; click **Calculate pattern**, review the result, then click **GENERATE DOORS**.
7. Inspect the generated fronts. Use Ctrl+Z to reverse the operation.

Defaults: 20 mm strip, 5 mm groove, 3 mm relief, 18 mm thickness when not matching an existing door. Cabinet clearances default to 3 mm per edge.

## Compatibility and limitations

Target: 3ds Max 2021–2025; initial operation reported successful by the maintainer, but specific versions and test cases have not yet been documented. The script estimates extents from bounding boxes; curved and tapered targets are not contour-matched. Check local orientation and rotated or mirrored objects. No client scenes or commercial assets are included.

See the [manual test plan](docs/TESTING.md) and [roadmap](docs/ROADMAP.md).

## License

Released under the [MIT License](LICENSE). This project is independent of Autodesk.
