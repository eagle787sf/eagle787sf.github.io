// =============================================================================
// Pip — cute poseable print-in-place desk robot
// Snapmaker U1, 4 x 0.4 mm toolheads, Snapmaker Orca
//
// Print orientation
//   The robot lies on its BACK. That back is the flat bed face (Z = 0).
//   Joint pins stand vertical, so every moving piece has its own bed contact
//   and the print needs no supports.
//
// After printing, stand Pip on the feet and pose the click joints.
//
// Filament / toolhead map
//   1 yellow  body, limbs, head shell, pins
//   2 black   pupils, smile, joint caps, foot pads
//   3 white   eyes, belly badge
//   4 red     cheeks, chest button, antenna tip
//
// Export one STL per color from this folder:
//   openscad -D 'part="yellow"' -o stl/pip_1_yellow.stl pip_poseable_robot.scad
//   openscad -D 'part="black"'  -o stl/pip_2_black.stl  pip_poseable_robot.scad
//   openscad -D 'part="white"'  -o stl/pip_3_white.stl  pip_poseable_robot.scad
//   openscad -D 'part="red"'    -o stl/pip_4_red.stl    pip_poseable_robot.scad
// =============================================================================

/* [Export] */
// preview | yellow | black | white | red | all
part = "preview";

/* [Size] */
// 1.0 keeps the printed footprint inside about 150 x 150 mm.
model_scale = 1.0;
// Front-to-back thickness of the body. Must stay taller than the hinge stack.
body_thickness = 22;
// Head is a little thicker so the face can sit proud of the body.
head_thickness = 25;
// 2D corner rounding. Keep at least 1.2 mm.
corner_r = 3.0;
// 45-degree chamfer on the front rim so top edges are not sharp.
front_chamfer = 1.4;

/* [Joints] */
// Running clearance on every moving surface. Do not go below 0.30 mm.
clearance = 0.40;
// Pin diameter. A thicker pin is stronger and easier for small hands.
pin_d = 6.4;
// Knuckle outside diameter. Must leave at least 1.2 mm of wall around the hole.
knuckle_d = 12.4;
// Height of each outer male knuckle.
male_knuckle_h = 4.2;
// Height of the middle female knuckle.
female_knuckle_h = 11.2;
// Click stops around each joint. 12 gives 30-degree posing steps.
detent_count = 12;
// How far the click bump enters a detent. 0 = free swing. 0.18 holds a pose.
detent_bite = 0.18;
// Diameter of each detent scallop cut into the female knuckle.
detent_scallop_d = 2.4;

/* [Segments] */
// 2 = upper arm + forearm with an elbow. 1 = one-piece arm.
arm_segments = 2;
// 2 = thigh + shin with a knee. 1 = one-piece leg.
leg_segments = 2;

/* [Quality] */
$fn = 36;
eps = 0.04;

// -----------------------------------------------------------------------------
// Derived joint sizes
// -----------------------------------------------------------------------------
hole_d       = pin_d + 2 * clearance;
knuckle_wall = (knuckle_d - hole_d) / 2;
hinge_h      = 2 * male_knuckle_h + 2 * clearance + female_knuckle_h;
female_z     = male_knuckle_h + clearance;

assert(clearance >= 0.30, "clearance must be at least 0.30 mm");
assert(knuckle_wall >= 1.20, "knuckle wall is thinner than 1.2 mm");
assert(hinge_h <= body_thickness, "raise body_thickness so the hinge fits");
assert(arm_segments == 1 || arm_segments == 2, "arm_segments must be 1 or 2");
assert(leg_segments == 1 || leg_segments == 2, "leg_segments must be 1 or 2");
assert(detent_count >= 6, "detent_count must be at least 6");

// Print-space layout. X = left/right, Y = feet-to-head, Z = back-to-face.
foot_y     = 11;
shin_y     = 26;
knee_y     = 42;
thigh_y    = 55;
hip_y      = 68;
torso_y    = 84;
shoulder_y = 92;
neck_y     = 106;
head_y     = 124;
antenna_y  = 138;

hip_x      = 12;
knee_x     = 12;
shoulder_x = 27;
elbow_x    = 54;
hand_x     = 66;

// Body slabs must stop short of neighboring hinge hardware by `clearance`.
shoulder_gap = shoulder_x + knuckle_d / 2 + clearance;
elbow_gap    = elbow_x - knuckle_d / 2 - clearance;
hip_gap      = hip_y - knuckle_d / 2 - clearance;
knee_gap     = knee_y - knuckle_d / 2 - clearance;

// -----------------------------------------------------------------------------
// Fast rounded solids. All of them sit on the bed.
// -----------------------------------------------------------------------------

module rounded_rect_2d(w, h, r) {
    rr = min(r, w / 2 - 0.05, h / 2 - 0.05);
    offset(rr)
        square([w - 2 * rr, h - 2 * rr], center = true);
}

// Slab with rounded XY corners, flat back, and a 45-degree front chamfer.
module rounded_slab(w, h, t, r = corner_r) {
    ch = min(front_chamfer, t / 3, r);
    hull() {
        linear_extrude(t - ch)
            rounded_rect_2d(w, h, r);
        translate([0, 0, t - ch])
            linear_extrude(ch)
                rounded_rect_2d(w - 2 * ch, h - 2 * ch, max(0.6, r - ch));
    }
}

module placed_slab(x, y, w, h, t, r = corner_r) {
    translate([x, y, 0])
        rounded_slab(w, h, t, r);
}

module at_xy(x, y) {
    translate([x, y, 0])
        children();
}

// -----------------------------------------------------------------------------
// Print-in-place click hinge. Pin axis is print Z.
// -----------------------------------------------------------------------------

module hinge_female() {
    translate([0, 0, female_z])
        difference() {
            cylinder(h = female_knuckle_h, d = knuckle_d);
            translate([0, 0, -eps])
                cylinder(h = female_knuckle_h + 2 * eps, d = hole_d);
            if (detent_bite > 0)
                for (i = [0 : detent_count - 1])
                    rotate([0, 0, i * 360 / detent_count])
                        translate([knuckle_d / 2, 0, -eps])
                            cylinder(h = female_knuckle_h + 2 * eps,
                                     d = detent_scallop_d, $fn = 16);
        }
}

// Envelope used to keep a parent body from fusing to a male hinge.
// Only the male knuckle bands and the child-side fork are cleared, so the
// parent can stay fused to the female knuckle in the middle of the stack.
module hinge_male_keepout(fork_dir = [1, 0]) {
    dir = fork_dir / norm(fork_dir);
    ang = atan2(dir[1], dir[0]);
    front_z = male_knuckle_h + clearance + female_knuckle_h + clearance;
    kd = knuckle_d + 2 * clearance;

    translate([0, 0, -eps])
        cylinder(h = male_knuckle_h + clearance + eps, d = kd);
    translate([0, 0, front_z - clearance])
        cylinder(h = male_knuckle_h + clearance + eps, d = kd);
    rotate([0, 0, ang])
        translate([0, -(knuckle_d / 2 + clearance), -eps])
            cube([knuckle_d / 2 + clearance + male_knuckle_h + 2.2,
                  knuckle_d + 2 * clearance,
                  hinge_h + 2 * eps]);
}

// Solid bridge that ties a male hinge to its limb after clearance cuts.
// It starts outside the parent female so the joint can still turn.
module hinge_male_bridge(fork_dir = [1, 0], reach = 14) {
    dir = fork_dir / norm(fork_dir);
    ang = atan2(dir[1], dir[0]);
    outer = knuckle_d / 2 + clearance;
    front_z = male_knuckle_h + clearance + female_knuckle_h + clearance;
    rotate([0, 0, ang]) {
        // Tie the bridge into the back and front male knuckles.
        translate([0, -4.4, 0])
            cube([reach, 8.8, male_knuckle_h]);
        translate([0, -4.4, front_z])
            cube([reach, 8.8, male_knuckle_h]);
        // In the female band, stay outside the socket so the joint can turn.
        translate([outer, -4.4, female_z])
            cube([reach - outer, 8.8, female_knuckle_h]);
    }
}

// Cut the pin tunnel through a parent body so the child pin can turn.
module hinge_pin_tunnel() {
    translate([0, 0, -eps])
        cylinder(h = hinge_h + 2 * eps, d = pin_d + 2 * clearance);
}

// Stem that fuses a female knuckle to its parent body, on the parent side.
module hinge_female_stem(stem_dir = [0, 1], reach = 10) {
    dir = stem_dir / norm(stem_dir);
    ang = atan2(dir[1], dir[0]);
    difference() {
        rotate([0, 0, ang])
            translate([0, -4.2, female_z])
                cube([reach, 8.4, female_knuckle_h]);
        // Leave the pin tunnel open so the child pin cannot fuse to the stem.
        translate([0, 0, female_z - eps])
            cylinder(h = female_knuckle_h + 2 * eps, d = pin_d + 2 * clearance);
    }
}

// Envelope used to keep a child limb from fusing to a female hinge.
// The pin core is left intact so the male pin is not cut away.
module hinge_female_keepout() {
    translate([0, 0, female_z - clearance])
        difference() {
            cylinder(h = female_knuckle_h + 2 * clearance,
                     d = knuckle_d + 2 * clearance);
            translate([0, 0, -eps])
                cylinder(h = female_knuckle_h + 2 * clearance + 2 * eps,
                         d = pin_d + 0.2);
        }
}

module hinge_male(fork_dir = [1, 0]) {
    dir = fork_dir / norm(fork_dir);
    ang = atan2(dir[1], dir[0]);
    front_z = male_knuckle_h + clearance + female_knuckle_h + clearance;
    flare_h = min(male_knuckle_h - 1.2, (knuckle_d - pin_d) / 2);

    // Continuous pin so the front knuckle is never a floating island.
    cylinder(h = hinge_h, d = pin_d);

    // Back knuckle sits on the bed, or on the limb that sits on the bed.
    cylinder(h = male_knuckle_h, d = knuckle_d);

    // Front knuckle grows at 45 degrees from the pin. No support needed.
    translate([0, 0, front_z]) {
        cylinder(h = flare_h, d1 = pin_d, d2 = pin_d + 2 * flare_h);
        translate([0, 0, flare_h])
            cylinder(h = male_knuckle_h - flare_h, d = knuckle_d);
    }

    // Side fork that ties the two male knuckles to the limb.
    rotate([0, 0, ang])
        translate([knuckle_d / 2 + clearance, -knuckle_d / 2, 0])
            cube([male_knuckle_h + 1.6, knuckle_d, hinge_h]);

    // Click bump. The fork flexes just enough to step from detent to detent.
    if (detent_bite > 0)
        rotate([0, 0, ang])
            translate([knuckle_d / 2 + clearance - detent_bite,
                       0,
                       female_z + female_knuckle_h / 2])
                sphere(d = detent_scallop_d - 0.5, $fn = 16);
}

module hinge_cap() {
    z_front = female_z + female_knuckle_h;
    translate([0, 0, z_front - 1.15])
        difference() {
            cylinder(h = 1.2, d = knuckle_d - 1.8);
            translate([0, 0, -eps])
                cylinder(h = 1.2 + 2 * eps, d = hole_d + 1.8);
        }
}

// -----------------------------------------------------------------------------
// Yellow moving islands
// -----------------------------------------------------------------------------

module torso_yellow() {
    difference() {
    union() {
        difference() {
            union() {
                placed_slab(0, torso_y, 34, 38, body_thickness, 5);
                placed_slab(-hip_x, 74, 11, 16, body_thickness, 2.4);
                placed_slab( hip_x, 74, 11, 16, body_thickness, 2.4);
            placed_slab(-20, shoulder_y, 12, 12, body_thickness, 2.4);
            placed_slab( 20, shoulder_y, 12, 12, body_thickness, 2.4);
                placed_slab(0, 96, 12, 10, body_thickness, 2.4);
            }
            // Keep-outs so thighs, arms, and head can move.
            at_xy(-hip_x, hip_y) hinge_male_keepout([0, -1]);
            at_xy( hip_x, hip_y) hinge_male_keepout([0, -1]);
            at_xy(-shoulder_x, shoulder_y) hinge_male_keepout([-1, 0]);
            at_xy( shoulder_x, shoulder_y) hinge_male_keepout([ 1, 0]);
            at_xy(0, neck_y) hinge_male_keepout([0, 1]);
            // Color recesses
            translate([0, torso_y - 2, body_thickness - 1.5])
                rounded_slab(16, 13, 1.8, 2.0);
            translate([0, torso_y + 10, body_thickness - 1.3])
                cylinder(h = 1.6, d = 8.2);
        }
        at_xy(-hip_x, hip_y) { hinge_female(); hinge_female_stem([0, 1], 12); }
        at_xy( hip_x, hip_y) { hinge_female(); hinge_female_stem([0, 1], 12); }
        at_xy(-shoulder_x, shoulder_y) { hinge_female(); hinge_female_stem([1, 0], 12); }
        at_xy( shoulder_x, shoulder_y) { hinge_female(); hinge_female_stem([-1, 0], 12); }
        at_xy(0, neck_y) { hinge_female(); hinge_female_stem([0, -1], 12); }
    }
        at_xy(-hip_x, hip_y) hinge_pin_tunnel();
        at_xy( hip_x, hip_y) hinge_pin_tunnel();
        at_xy(-shoulder_x, shoulder_y) hinge_pin_tunnel();
        at_xy( shoulder_x, shoulder_y) hinge_pin_tunnel();
        at_xy(0, neck_y) hinge_pin_tunnel();
    }
}

module head_yellow() {
    difference() {
        union() {
            difference() {
                union() {
                    placed_slab(0, head_y, 38, 24, head_thickness, 8);
                    at_xy(0, neck_y) hinge_male([0, 1]);
                    placed_slab(0, 116, 14, 10, body_thickness, 2.6);
                    placed_slab(0, antenna_y - 3, 7.4, 13, body_thickness, 2.4);
                    at_xy(0, antenna_y + 2) cylinder(h = body_thickness, d = 10.4);
                }
                at_xy(0, neck_y) hinge_female_keepout();
            }
            at_xy(0, neck_y) hinge_male_bridge([0, 1], 14);
        }
        translate([-9, head_y + 2, head_thickness - 2.1])
            scale([1.15, 1.3, 1]) cylinder(h = 2.4, d = 11);
        translate([ 9, head_y + 2, head_thickness - 2.1])
            scale([1.15, 1.3, 1]) cylinder(h = 2.4, d = 11);
        // Shallow smile groove. The black smile sits in this recess.
        translate([0, head_y - 7.4, head_thickness - 1.15])
            rotate([90, 0, 0])
                cylinder(h = 1.5, d = 10.5, center = true);
        translate([-13.5, head_y - 4, head_thickness - 1.15])
            cylinder(h = 1.4, d = 6.0);
        translate([ 13.5, head_y - 4, head_thickness - 1.15])
            cylinder(h = 1.4, d = 6.0);
        translate([0, antenna_y + 2, body_thickness - 1.5])
            cylinder(h = 1.8, d = 8.0);
    }
}

module upper_arm_yellow(side) {
    difference() {
        union() {
            difference() {
                union() {
                    at_xy(side * shoulder_x, shoulder_y) hinge_male([side, 0]);
                    placed_slab(side * ((shoulder_gap + elbow_gap) / 2), shoulder_y,
                                elbow_gap - shoulder_gap, 13, body_thickness, 3.2);
                    if (arm_segments == 1) {
                        placed_slab(side * 54, shoulder_y, 16, 13, body_thickness, 3.2);
                        placed_slab(side * hand_x, shoulder_y, 14, 15, body_thickness, 5);
                    }
                }
                at_xy(side * shoulder_x, shoulder_y) hinge_female_keepout();
                if (arm_segments == 2)
                    at_xy(side * elbow_x, shoulder_y) hinge_male_keepout([side, 0]);
            }
            if (arm_segments == 2)
                at_xy(side * elbow_x, shoulder_y) {
                    hinge_female();
                    hinge_female_stem([-side, 0], 10);
                }
            at_xy(side * shoulder_x, shoulder_y) hinge_male_bridge([side, 0], 12);
        }
        if (arm_segments == 2)
            at_xy(side * elbow_x, shoulder_y) hinge_pin_tunnel();
    }
}

module forearm_yellow(side) {
    if (arm_segments == 2) {
        difference() {
            union() {
                at_xy(side * elbow_x, shoulder_y) hinge_male([side, 0]);
                placed_slab(side * ((elbow_x + knuckle_d / 2 + clearance + hand_x) / 2),
                            shoulder_y, 14, 13, body_thickness, 3.2);
                placed_slab(side * hand_x, shoulder_y, 14, 16, body_thickness, 5.2);
            }
            at_xy(side * elbow_x, shoulder_y) hinge_female_keepout();
        }
        at_xy(side * elbow_x, shoulder_y) hinge_male_bridge([side, 0], 12);
    }
}

module thigh_yellow(side) {
    difference() {
        union() {
            difference() {
                union() {
                    at_xy(side * hip_x, hip_y) hinge_male([0, -1]);
                    placed_slab(side * hip_x, (hip_gap + knee_y + knuckle_d / 2 + clearance) / 2,
                                13, hip_gap - (knee_y + knuckle_d / 2 + clearance), body_thickness, 3.0);
                    if (leg_segments == 1) {
                        placed_slab(side * hip_x, 33, 13, 18, body_thickness, 3.0);
                        placed_slab(side * hip_x, foot_y, 18, 16, body_thickness, 4.4);
                    }
                }
                at_xy(side * hip_x, hip_y) hinge_female_keepout();
                if (leg_segments == 2) {
                    at_xy(side * knee_x, knee_y) hinge_male_keepout([0, -1]);
                    // Shin keep-out so the thigh cannot fuse to the lower leg.
                    translate([side * knee_x - 12, knee_y - 40, -eps])
                        cube([24, 40 - knuckle_d / 2 - clearance, body_thickness + 2 * eps]);
                }
            }
            if (leg_segments == 2)
                at_xy(side * knee_x, knee_y) {
                    hinge_female();
                    hinge_female_stem([0, 1], 10);
                }
            at_xy(side * hip_x, hip_y) hinge_male_bridge([0, -1], 12);
        }
        if (leg_segments == 2)
            at_xy(side * knee_x, knee_y) hinge_pin_tunnel();
    }
}

module shin_yellow(side) {
    if (leg_segments == 2) {
        difference() {
            union() {
                at_xy(side * knee_x, knee_y) hinge_male([0, -1]);
                placed_slab(side * knee_x, (knee_gap + foot_y + 6) / 2,
                            13, knee_gap - (foot_y + 6) + 2.0, body_thickness, 3.0);
                placed_slab(side * knee_x, foot_y, 19, 16, body_thickness, 4.6);
            }
            at_xy(side * knee_x, knee_y) hinge_female_keepout();
            // Thigh keep-out so the shin cannot fuse to the upper leg.
            translate([side * knee_x - 12, knee_y + knuckle_d / 2 + clearance, -eps])
                cube([24, 30, body_thickness + 2 * eps]);
        }
        at_xy(side * knee_x, knee_y) hinge_male_bridge([0, -1], 12);
    }
}

module color_yellow() {
    torso_yellow();
    head_yellow();
    upper_arm_yellow(-1);
    upper_arm_yellow( 1);
    forearm_yellow(-1);
    forearm_yellow( 1);
    thigh_yellow(-1);
    thigh_yellow( 1);
    shin_yellow(-1);
    shin_yellow( 1);
}

// -----------------------------------------------------------------------------
// Black, white, and red details. These sit in recesses so they stay fused
// to the yellow body and never become loose small parts.
// -----------------------------------------------------------------------------

module color_black() {
    translate([-9, head_y + 2, head_thickness - 0.85])
        cylinder(h = 1.15, d = 5.0);
    translate([ 9, head_y + 2, head_thickness - 0.85])
        cylinder(h = 1.15, d = 5.0);

        translate([0, head_y - 8.2, head_thickness - 1.05])
            difference() {
                cylinder(h = 1.2, d = 11.0);
                translate([0, 2.4, -eps])
                    cylinder(h = 1.2 + 2 * eps, d = 11.0);
                translate([-7, -7.2, -eps])
                    cube([14, 7.2, 1.2 + 2 * eps]);
            }

    at_xy(-hip_x, hip_y) hinge_cap();
    at_xy( hip_x, hip_y) hinge_cap();
    at_xy(-shoulder_x, shoulder_y) hinge_cap();
    at_xy( shoulder_x, shoulder_y) hinge_cap();
    at_xy(0, neck_y) hinge_cap();
    if (arm_segments == 2) {
        at_xy(-elbow_x, shoulder_y) hinge_cap();
        at_xy( elbow_x, shoulder_y) hinge_cap();
    }
    if (leg_segments == 2) {
        at_xy(-knee_x, knee_y) hinge_cap();
        at_xy( knee_x, knee_y) hinge_cap();
    }

    translate([-knee_x, foot_y, body_thickness - 1.05])
        rounded_slab(11, 7.5, 1.2, 1.6);
    translate([ knee_x, foot_y, body_thickness - 1.05])
        rounded_slab(11, 7.5, 1.2, 1.6);
}

module color_white() {
    translate([-9, head_y + 2, head_thickness - 1.95])
        scale([1.15, 1.3, 1]) cylinder(h = 2.15, d = 10.5);
    translate([ 9, head_y + 2, head_thickness - 1.95])
        scale([1.15, 1.3, 1]) cylinder(h = 2.15, d = 10.5);
    translate([0, torso_y - 2, body_thickness - 1.4])
        rounded_slab(15.2, 12.2, 1.65, 2.0);
}

module color_red() {
    translate([-13.5, head_y - 4, head_thickness - 1.0])
        cylinder(h = 1.15, d = 5.4);
    translate([ 13.5, head_y - 4, head_thickness - 1.0])
        cylinder(h = 1.15, d = 5.4);
    translate([0, torso_y + 10, body_thickness - 1.15])
        cylinder(h = 1.35, d = 7.5);
    translate([0, antenna_y + 2, body_thickness - 1.35])
        cylinder(h = 1.55, d = 7.3);
}

module robot_preview() {
    color("Gold")    color_yellow();
    color("Black")   color_black();
    color("White")   color_white();
    color("Crimson") color_red();
}

module robot_all() {
    color_yellow();
    color_black();
    color_white();
    color_red();
}

scale(model_scale) {
    if (part == "preview")     robot_preview();
    else if (part == "yellow") color_yellow();
    else if (part == "black")  color_black();
    else if (part == "white")  color_white();
    else if (part == "red")    color_red();
    else if (part == "all")    robot_all();
    else                       robot_preview();
}
