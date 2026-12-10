// Fan duct reconstructed from the measured scan envelope and the reference photo.
// Dimensions are in millimeters. The rectangular mouth rests on the build plate.

/* [Output] */
part = "adapter"; // [adapter, rectangular_coupon, round_coupon]

/* [Rectangular connection] */
mouth_outer = [53, 27];
mouth_corner_radius = 2.5;
mouth_fit_clearance = 0; // Per side, subtracted from the outer fit dimensions.
mouth_collar_height = 7.5;
flange_outer = [57.5, 32.5];
flange_corner_radius = 3.5;
flange_ramp_height = 3.5;
flange_band_height = 2;

/* [Transition and round connection] */
transition_start = [42, 32.4];
transition_corner_radius = 9;
transition_height = 11.25;
spigot_outer_diameter = 32.4;
spigot_fit_clearance = 0; // Radial clearance, subtracted from the outer radius.
spigot_length = 37.5;
wall = 1.8;

/* [Fit coupons and resolution] */
round_coupon_height = 8;
arc_segments = 24;

/* [Hidden] */
epsilon = 0.01;
mouth_xy = mouth_outer - [2, 2] * mouth_fit_clearance;
mouth_radius = mouth_corner_radius - mouth_fit_clearance;
spigot_radius = spigot_outer_diameter / 2 - spigot_fit_clearance;
z_collar = mouth_collar_height;
z_ramp = z_collar + flange_ramp_height;
z_flange = z_ramp + flange_band_height;
z_spigot = z_flange + transition_height;
z_end = z_spigot + spigot_length;

function rounded_rect_profile(z, size, radius) = [z, size, radius];
function round_profile(z, radius) = [z, [2 * radius, 2 * radius], radius];
function at_z(p, z) = [z, p[1], p[2]];
function inset(p, d) = [p[0], p[1] - [2, 2] * d, p[2] - d];
function full_profile(p) = p[2] > 0 && min(p[1]) >= 2 * p[2] - epsilon;

mouth = rounded_rect_profile(0, mouth_xy, mouth_radius);
flange = rounded_rect_profile(z_ramp, flange_outer, flange_corner_radius);
shoulder = rounded_rect_profile(z_flange, transition_start, transition_corner_radius);
spigot = round_profile(z_spigot, spigot_radius);

// Converge across the wide axis inside the collar before expanding in depth.
// The first two cavity sections stay inside the fitted collar envelope.
cavity_entry = inset(mouth, wall);
cavity_collar = rounded_rect_profile(z_collar,
    [max(transition_start[0] - 2 * wall, (mouth_xy[0] + transition_start[0]) / 2 - 2 * wall),
     cavity_entry[1][1]],
    max(cavity_entry[2], (cavity_entry[2] + transition_corner_radius - wall) / 2));
cavity_shoulder = inset(shoulder, wall);
cavity_spigot = inset(spigot, wall);

function support_distance(p, angle) =
    (p[1][0] / 2 - p[2]) * abs(cos(angle))
    + (p[1][1] / 2 - p[2]) * abs(sin(angle)) + p[2];
function max_expansion(a, b) =
    max([for (angle = [0:90]) support_distance(b, angle) - support_distance(a, angle)]);

module validate_parameters() {
    assert(part == "adapter" || part == "rectangular_coupon" || part == "round_coupon",
        "Select adapter, rectangular_coupon, or round_coupon.");
    assert(mouth_fit_clearance >= 0 && spigot_fit_clearance >= 0,
        "Fit clearances must be nonnegative.");
    assert(wall > 0 && mouth_collar_height > epsilon && flange_ramp_height > epsilon &&
           flange_band_height > epsilon && transition_height > epsilon && spigot_length > epsilon,
        "Wall and section heights must be positive.");
    assert(round_coupon_height > 0 && round_coupon_height <= spigot_length,
        "The round coupon must fit within the spigot.");
    assert(arc_segments >= 8 && arc_segments == floor(arc_segments),
        "Use an integer arc resolution of at least eight segments per quadrant.");
    assert(len(mouth_outer) == 2 && len(flange_outer) == 2 && len(transition_start) == 2,
        "Rectangular profiles require width and depth.");
    assert(min([for (p = [mouth, flange, shoulder, spigot, cavity_entry,
                          cavity_collar, cavity_shoulder, cavity_spigot])
                    full_profile(p) ? 1 : 0]) == 1,
        "A profile is too small for its wall or corner radius.");
    assert(mouth_xy[0] >= transition_start[0] &&
           max_expansion(cavity_entry, cavity_collar) <= epsilon,
        "The cavity must stay within the rectangular collar.");
    assert(max_expansion(flange, shoulder) <= epsilon,
        "The transition shoulder must fit inside the flange.");
    assert(max_expansion(mouth, flange) <= flange_ramp_height - 2 * epsilon &&
           max_expansion(shoulder, spigot) <= transition_height - epsilon,
        "An exterior expansion exceeds 45 degrees from vertical.");
    assert(max_expansion(cavity_collar, cavity_entry) <= z_collar &&
           max_expansion(cavity_shoulder, cavity_collar) <= z_flange - z_collar &&
           max_expansion(cavity_spigot, cavity_shoulder) <= transition_height,
        "An interior contraction exceeds 45 degrees from vertical.");
    assert(max_expansion(inset(mouth, wall), cavity_collar) <= epsilon &&
           max_expansion(inset(flange, wall), cavity_shoulder) <= epsilon,
        "The cavity exceeds the clearance for the requested wall.");
    children();
}

module profile_2d(size, radius) {
    core = size - [2, 2] * radius;
    if (max(core) < epsilon)
        circle(r = radius, $fn = 4 * arc_segments);
    else
        hull()
            for (x = [-1, 1], y = [-1, 1])
                translate([x * core[0] / 2, y * core[1] / 2])
                    circle(r = radius, $fn = 4 * arc_segments);
}

module loft_section(lower, upper) {
    hull() {
        translate([0, 0, lower[0]])
            linear_extrude(epsilon)
                profile_2d(lower[1], lower[2]);
        translate([0, 0, upper[0] - epsilon])
            linear_extrude(epsilon)
                profile_2d(upper[1], upper[2]);
    }
}

module outside() {
    loft_section(mouth, at_z(mouth, z_collar + epsilon));
    loft_section(at_z(mouth, z_collar), flange);
    loft_section(at_z(flange, z_ramp - epsilon), at_z(flange, z_flange));
    loft_section(at_z(shoulder, z_flange - epsilon), spigot);
    loft_section(at_z(spigot, z_spigot - epsilon), at_z(spigot, z_end));
}

module airway() {
    loft_section(at_z(cavity_entry, -epsilon), at_z(cavity_collar, z_collar + epsilon));
    loft_section(cavity_collar, at_z(cavity_shoulder, z_flange + epsilon));
    loft_section(cavity_shoulder, cavity_spigot);
    loft_section(at_z(cavity_spigot, z_spigot - epsilon), at_z(cavity_spigot, z_end + epsilon));
}

module adapter() {
    difference() {
        outside();
        airway();
    }
}

module rectangular_coupon() {
    extent = max(max(mouth_xy), max(flange_outer));
    intersection() {
        adapter();
        translate([-extent, -extent, 0])
            cube([2 * extent, 2 * extent, z_flange]);
    }
}

module round_coupon() {
    difference() {
        cylinder(h = round_coupon_height, r = spigot_radius, $fn = 4 * arc_segments);
        translate([0, 0, -epsilon])
            cylinder(h = round_coupon_height + 2 * epsilon, r = spigot_radius - wall,
                $fn = 4 * arc_segments);
    }
}

validate_parameters() {
    if (part == "rectangular_coupon")
        rectangular_coupon();
    else if (part == "round_coupon")
        round_coupon();
    else
        adapter();
}
