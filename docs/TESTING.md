# Manual release verification

Status: maintainer reports initial successful operation (2026-12-14); individual test cases and 3ds Max version remain unverified. Save a copy of your scene before testing.

| Test | Expected result | Status |
|---|---|---|
| Run in Max 2021 and 2025 | Dialog opens without Listener errors | Pending |
| 600 x 18 x 800 mm door; 20/5/3 mm settings | 24 strips, 2.5 mm symmetric margins | Pending |
| Multiple door sizes | One new object per target | Pending |
| Rotated front; positive and negative depth | Correct orientation | Pending |
| Grouped geometry | Fits group bounds; no duplicate output | Pending |
| Cabinet body 600 x 550 x 800 mm; 3 mm edge clearances | Front 594 x 794 mm, thickness 18 mm | Pending |
| Material and UVW | Material copied when enabled; editable mapping | Pending |
| Hide originals and Undo | Visibility restored; new geometry removed | Pending |
| Invalid thickness/groove depth | Clear error, no new nodes | Pending |
| Mesh inspection | Closed mesh; correct normals | Pending |
| Save and reopen | Generated geometry persists | Pending |

Pattern arithmetic: floor((600+5)/(20+5)) = 24; (600-24*20-23*5)/2 = 2.5 mm. This is not a runtime test result.
