# Fan adapter

This is a fit prototype for a small fan duct with a rectangular collar, a stop flange, and a round warm-forming socket for a metal fitting. The open passage narrows across the long axis of the rectangular mouth and blends into the round connection.

The scan was aligned to the round tube axis and the long sides of the rectangular collar. Cross-sections provided the approximate dimensions. The photo helped interpret the rectangular lip and stop flange. The OpenSCAD source builds the part from independent rounded rectangles and circles.

| Feature | Default, mm | Basis |
| --- | ---: | --- |
| Rectangular collar exterior | 54.2 × 28.3, corner R2.5 | Fixed nominal mating width and depth |
| Rectangular opening | 50.6 × 24.7 | Derived from the modeled wall |
| Straight collar engagement | 9 | Distance from the inlet face to the square stop shoulder |
| Stop flange exterior | 59.2 × 33.3, corner R5 | Uniform 2.5 mm offset from the collar |
| Stop flange height | 5 | Height above the square stop shoulder |
| Round spigot outside diameter | 32.4 | Radius fits across several scan sections |
| Straight spigot length | 16 | Shortened round connection |
| Round socket entrance diameter | 26.6 | Lead-in chamfer |
| Warm-forming bore | Ø25.1 over a nominal depth of 13 | Tight starting geometry for the measured fitting |
| Nominal wall at the inlet and upstream round passage | 1.8 | FDM starting value |
| Overall length | 40.25 | Inlet face to spigot end |

The two connections share a centerline. The rectangular inlet's outside width and depth are fixed at 54.2 × 28.3 mm. The 25.1 mm bore gives 0.24 mm nominal radial interference against the measured 25.58 mm metal thread diameter. A shallow right-hand starter groove uses a provisional 1.814 mm pitch and a 0.4 mm radial depth. The heated fitting forms the remaining engagement during insertion. The exact metal thread standard and physical retention are unverified.

## Export

`fan_adapter.scad` exports the complete adapter in its print orientation.

```powershell
& 'C:\WGA\openscad-2021.01\openscad.com' --export-format binstl -o fan_adapter.stl fan_adapter.scad
```

## 2D dimensioned drawing

Generate the A3 drawing of the current adapter with:

```powershell
python draw_fan_adapter_2d.py
```

The current drawing is `output/pdf/fan_adapter_2d_drawing_rev_c.pdf`. It includes the rectangular inlet profile, square stop flange, and warm-forming socket. The drawing is marked `NTS`. Use the listed dimensions when checking the part.

## Print and check the fit

- Place the rectangular mouth flat on the build plate and leave the socket pointing up. The square flange has a flat 2.5 mm overhang. In **Preview**, check its underside and keep any required support localized to the underside. Keep support out of the collar and socket. Remove residue from the seating face before checking fit.
- Use a Bambu Lab X2D, a 0.6 mm nozzle, a 0.20 mm **Layer height** as a starting point, and the matching PETG filament preset. In **Preview**, check continuous wall paths, first-layer flare at the inlet, and the visibility of the starter groove and bore taper.
- Check axial seating and retention after the formed joint has cooled. If adjustment is needed, tune `forming_bore_diameter` for internal fit and `spigot_fit_clearance` for external fit.
- Physical fit, operating temperature, and vibration resistance remain to be tested.

## Digital checks

The adapter rendered as a closed, connected mesh with a through opening in OpenSCAD 2021.01. The round socket mesh has a Ø25.1 mm forming bore and a Ø25.9 mm starter groove root. Downward-facing socket surfaces measured up to 42.2° from vertical. The inlet stop flange has a deliberate horizontal overhang. Slicer toolpaths and physical fit are pending.
