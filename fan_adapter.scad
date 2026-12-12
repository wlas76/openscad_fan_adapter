// Fan duct reconstructed from the measured scan envelope and the reference photo.
// Dimensions are in millimeters. The rectangular mouth rests on the build plate.

/* [Rectangular connection] */
mouth_corner_radius = 2.5;
mouth_collar_height = 9;
flange_overhang = 2.5;
flange_height = 5;

/* [Transition and round connection] */
transition_start = [42, 32.4];
transition_corner_radius = 9;
transition_height = 10.25;
spigot_outer_diameter = 32.4;
spigot_fit_clearance = 0; // Radial clearance, subtracted from the outer radius.
spigot_length = 16;
wall = 1.8;

/* [Warm-forming socket] */
forming_bore_diameter = 25.1;
forming_depth = 13;
forming_taper_height = 2.2;
entry_chamfer = 0.75;
starter_pitch = 25.4 / 14;
starter_turns = 2;
starter_groove_depth = 0.4;

/* [Resolution] */
arc_segments = 24;

/* [Hidden] */
// Fixed nominal mating envelope. The rectangular inlet has no fit allowance.
mouth_outer = [54.2, 28.3];
mouth_fit_clearance = 0;
epsilon = 0.01;
mouth_xy = mouth_outer - [2, 2] * mouth_fit_clearance;
mouth_radius = mouth_corner_radius - mouth_fit_clearance;
spigot_radius = spigot_outer_diameter / 2 - spigot_fit_clearance;
flow_radius = spigot_radius - wall;
forming_radius = forming_bore_diameter / 2;
starter_half_width = 0.35 * starter_pitch;
z_collar = mouth_collar_height;
z_flange = z_collar + flange_height;
z_spigot = z_flange + transition_height;
z_end = z_spigot + spigot_length;

function rounded_rect_profile(z, size, radius) = [z, size, radius];
function round_profile(z, radius) = [z, [2 * radius, 2 * radius], radius];
function at_z(p, z) = [z, p[1], p[2]];
function inset(p, d) = [p[0], p[1] - [2, 2] * d, p[2] - d];
function full_profile(p) = p[2] > 0 && min(p[1]) >= 2 * p[2] - epsilon;

mouth = rounded_rect_profile(0, mouth_xy, mouth_radius);
// Offset the straight sides and the corner arcs by the same amount.
flange = at_z(inset(mouth, -flange_overhang), z_collar);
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
    assert(mouth[1] == [54.2, 28.3] && mouth_fit_clearance == 0,
        "The rectangular inlet outside dimensions are fixed at 54.2 x 28.3 mm.");
    assert(spigot_fit_clearance >= 0, "Spigot fit clearance must be nonnegative.");
    assert(wall > 0 && mouth_collar_height > epsilon && flange_height > epsilon &&
           transition_height > epsilon && spigot_length > epsilon,
        "Wall and section heights must be positive.");
    assert(forming_radius > 0 && forming_radius < flow_radius &&
           forming_taper_height >= flow_radius - forming_radius &&
           forming_depth + forming_taper_height < spigot_length - epsilon,
        "The forming bore and its self-supporting taper must fit within the spigot.");
    assert(entry_chamfer > 0 && forming_radius + entry_chamfer <= flow_radius &&
           starter_pitch > 0 && starter_turns > 0 && starter_groove_depth > 0 &&
           forming_radius + starter_groove_depth <= flow_radius &&
           starter_groove_depth + 0.15 <= starter_half_width &&
           starter_turns * starter_pitch > entry_chamfer + starter_half_width &&
           starter_turns * starter_pitch + starter_half_width < forming_depth,
        "The starter groove and entry chamfer must fit within the forming socket.");
    assert(arc_segments >= 8 && arc_segments == floor(arc_segments),
        "Use an integer arc resolution of at least eight segments per quadrant.");
    assert(len(mouth_outer) == 2 && len(transition_start) == 2,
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
    assert(max_expansion(flange, mouth) < -epsilon,
        "The stop flange must extend beyond the collar around the entire inlet.");
    assert(max_expansion(shoulder, spigot) <= transition_height - epsilon,
        "The exterior transition exceeds 45 degrees from vertical.");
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
    // The horizontal underside is the seating face. Inspect its overhang in the slicer.
    translate([0, 0, flange[0]])
        linear_extrude(flange_height)
            profile_2d(flange[1], flange[2]);
    loft_section(at_z(shoulder, z_flange - epsilon), spigot);
    loft_section(at_z(spigot, z_spigot - epsilon), at_z(spigot, z_end));
}

module starter_groove(top_z) {
    // A shallow right-hand guide leaves the deeper bore available for warm forming.
    // The triangular groove uses approximately 45-degree flanks from vertical.
    sweep_height = starter_turns * starter_pitch + starter_half_width + epsilon;
    steps = ceil(4 * arc_segments * sweep_height / starter_pitch);
    bottom_z = top_z - starter_turns * starter_pitch;
    points = [for (step = [0:steps])
        let(rise = sweep_height * step / steps,
            angle = 360 * rise / starter_pitch,
            inner = forming_radius - 0.15,
            outer = forming_radius - 0.05 + (starter_groove_depth + 0.05) *
                min(1, rise / (0.35 * starter_pitch)))
        for (profile_pt = [[inner, -starter_half_width], [outer, 0], [inner, starter_half_width]])
            [profile_pt[0] * cos(angle), profile_pt[0] * sin(angle), bottom_z + rise + profile_pt[1]]
    ];
    faces = concat(
        [[2, 1, 0]],
        [for (step = [0:steps - 1], side = [0:2])
            let(a = 3 * step + side, b = 3 * step + (side + 1) % 3)
            each [[a, b, b + 3], [a, b + 3, a + 3]]],
        [[3 * steps, 3 * steps + 1, 3 * steps + 2]]
    );
    polyhedron(points, faces, convexity = 6);
}

module spigot_bore(base_z) {
    taper_top = spigot_length - forming_depth;
    translate([0, 0, base_z])
        rotate_extrude($fn = 4 * arc_segments)
            polygon([
                [0, -epsilon],
                [flow_radius, -epsilon],
                [flow_radius, taper_top - forming_taper_height],
                [forming_radius, taper_top],
                [forming_radius, spigot_length - entry_chamfer],
                [forming_radius + entry_chamfer, spigot_length],
                [forming_radius + entry_chamfer, spigot_length + epsilon],
                [0, spigot_length + epsilon]
            ]);
    starter_groove(base_z + spigot_length);
}

module airway() {
    loft_section(at_z(cavity_entry, -epsilon), at_z(cavity_collar, z_collar + epsilon));
    loft_section(cavity_collar, at_z(cavity_shoulder, z_flange + epsilon));
    loft_section(cavity_shoulder, cavity_spigot);
    spigot_bore(z_spigot);
}

module adapter() {
    difference() {
        outside();
        airway();
    }
}

validate_parameters() adapter();
