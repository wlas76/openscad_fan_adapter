# Fan adapter

This is a fit prototype for a small fan duct with a rectangular collar, a stop flange, and a round spigot. The open passage narrows across the long axis of the rectangular mouth and blends into the round tube.

The scan was aligned to the round tube axis and the long sides of the rectangular collar. Cross-sections provided the approximate dimensions. The photo helped interpret the rectangular lip and stop flange. The OpenSCAD source builds the part from independent rounded rectangles and circles.

| Feature | Default, mm | Basis |
| --- | ---: | --- |
| Rectangular collar exterior | 53 × 27, corner R2.5 | Approximate scan envelope and photo |
| Rectangular opening | 49.4 × 23.4 | Derived from the modeled wall |
| Straight collar engagement | 7.5 | Design choice to leave room for the flange ramp |
| Stop flange exterior | 57.5 × 32.5 | Approximate scan envelope with scan fragments excluded |
| Round spigot outside diameter | 32.4 | Radius fits across several scan sections |
| Straight spigot length | 37.5 | Approximate scan profile |
| Round opening diameter | 28.8 | Derived from the modeled wall. The scan interior is incomplete. |
| Nominal wall in the straight sections | 1.8 | FDM starting value |
| Overall length | 61.75 | Approximate aligned scan length |

The two connections share a centerline. The model regularizes the rough scan and uses a gradual flange ramp on the build-plate side. Check mating dimensions, corner shape, available insertion depth, and the round bore on the original parts before committing to a full print. The supplied fit adjustments start at zero.

## Export

`fan_adapter.scad` defaults to the complete adapter. Select `rectangular_coupon` for the collar and flange, or `round_coupon` for an 8 mm ring with the same outer diameter and wall as the round spigot. Each mode exports in its print orientation.

```powershell
& 'C:\WGA\openscad-2021.01\openscad.com' -o fan_adapter.stl fan_adapter.scad
& 'C:\WGA\openscad-2021.01\openscad.com' -D 'part="rectangular_coupon"' -o rectangular_coupon.stl fan_adapter.scad
& 'C:\WGA\openscad-2021.01\openscad.com' -D 'part="round_coupon"' -o round_coupon.stl fan_adapter.scad
```

## Print and check the fit

- Place the rectangular mouth flat on the build plate and leave the spigot pointing up. The full part is designed to print with **Enable support** off.
- Start with a Bambu Lab X2D, a 0.4 mm nozzle, a 0.20 mm **Layer height**, and the matching PETG filament preset. Try **Wall loops** at 4 and confirm that the wall toolpaths are continuous around both openings.
- In **Preview**, check the first-layer collar corners, the underside of the flange ramp, and the narrowing inner walls. The ramp is designed to stay at or below 45° from vertical. Inspect the rectangular mouth for first-layer flare before evaluating its fit.
- Print both coupons in the same material, orientation, and process as the full part. Seat the rectangular coupon against the stop and check the insertion depth and corner clearance. Test the round ring against its mating part. Increase `mouth_fit_clearance` per side or `spigot_fit_clearance` radially if the corresponding external fit is tight. If the measured nominal dimensions are larger than the defaults, update `mouth_outer` or `spigot_outer_diameter`. Rerender and recheck the coupon after each adjustment.
- Physical fit, operating temperature, and vibration resistance remain to be tested.

## Digital checks

The adapter and both coupons rendered in OpenSCAD 2021.01. Each STL has one closed, consistently oriented mesh with a through opening. Mesh checks found no unsupported downward-facing facets steeper than 45° from vertical above the build plate, within a 0.1° measurement tolerance. The smallest sampled horizontal separation between the inner and outer walls was about 1.79 mm. Slicer toolpaths and physical fit are pending.
