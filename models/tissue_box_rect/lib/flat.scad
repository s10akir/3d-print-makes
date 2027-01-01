// 底面開閉式。X = 長辺、Y = 短辺。本体は天面、蓋は底面がそれぞれ Z = 0。
include <four_fit.scad>

footprint = [inner.x + 2*wall, inner.y + 2*wall];
body_h = plate + inner.z;
seat_depth = layers_up(2.7);  // 底蓋用。粘着層込みで約 2.7 mm（9 層）
lid_t = seat_depth + layers_up(1.5);  // くぼみ上にブリッジを含め 5 層
pair_pitch = inner.x / 2;
lid_span = 42;
short_rise = 0.60;

assert(footprint.x <= build_volume.x && footprint.y <= build_volume.y);
assert(max(body_h, lid_t + rim_h) <= build_volume.z);
assert(pair_pitch > rib_span && pair_pitch + rib_span < inner.x - 2*corner_gap);
assert(seat.y < inner.y - 2*(rim_gap + rim_t + 0.6));
assert(opening.x < inner.x && opening.x >= opening.y && opening.y < inner.y);
echo(inner = inner, outer = [footprint.x, footprint.y, body_h + lid_t]);

module flat_plate(size, h) {
    translate([-size.x/2, -size.y/2, 0]) cube([size.x, size.y, h]);
}

// 長辺を 2 区画に分け、各区画で受けと蓋の突条の中心を揃える。
// 短辺は指掛かりをなくしても、突条は中央を避けた従来の位置に残す。
// 長辺の突条だけ高くした場合も、抜き側の斜面を 45° 以下に保つ。
module flat_ribs(lid, long_rise = rise, long_span = lid_span) {
    peak = rib_z + max(ramp, layers_up(long_rise));
    tip = peak + land + lead;
    assert(tip <= rim_h + 1e-6 && long_span <= rib_span);
    long_shape = [[-0.2, rib_z], [0, rib_z], [long_rise, peak],
                  [long_rise, peak + land], [0, tip], [-0.2, tip]];
    gap = lid ? rim_gap : 0;
    both_sides() for (s = [-1, 1]) {
        translate([s * pair_pitch/2, inner.y/2 - gap, 0]) rotate([0, 0, 90])
            profile(lid ? long_shape : catch_shape(receiver_bead),
                    lid ? long_span : rib_span);
        translate([inner.x/2 - gap, s * (side_start + side_span/2), 0])
            profile(lid ? rib_shape(short_rise) : catch_shape(receiver_bead), side_span);
    }
}

module flat_body() {
    difference() {
        flat_plate(footprint, body_h);
        translate([0, 0, plate]) flat_plate(inner, inner.z + 1);
        // 平置きなので長穴の両端を半円にできる。
        hull() for (s = [-1, 1])
            translate([s * (opening.x - opening.y)/2, 0, -1])
                cylinder(d = opening.y, h = plate + 2, $fn = 96);
    }
    translate([0, 0, body_h - rib_z]) mirror([0, 0, 1]) flat_ribs(false);
}

// 長辺の根元の補強と突条を独立して調整する。
module flat_lid(root_w = 0.6, root_h = 0.6, long_rise = rise, long_span = lid_span) {
    assert(root_h < rib_z && rim_gap + rim_t + root_w < (inner.y - seat.y)/2);
    echo(floor_clear_depth = inner.y - 2*(rim_gap + rim_t + root_w));
    difference() {
        flat_plate(footprint, lid_t);
        for (s = [-1, 1])
            translate([s * sheet_pitch/2, 0, -1]) flat_plate(seat, seat_depth + 1);
    }
    translate([0, 0, lid_t]) {
        both_sides() {
            translate([inner.x/2 - rim_gap, 0, 0])
                rim_edge(inner.y - 2*rim_gap, rim_h);
            translate([0, inner.y/2 - rim_gap, 0]) rotate([0, 0, 90])
                rim_edge(inner.x - 2*rim_gap, rim_h, root_w, root_h);
        }
        flat_ribs(true, long_rise, long_span);
    }
}

module flat_strong_lid() {
    long_rise = 1.2;
    root_t = walls(6);
    assert(inner.y - 2*(rim_gap + root_t) >= 100, "パックの奥行きが不足");
    echo(root_thickness = root_t, overlap = receiver_bead + long_rise - rim_gap,
         closed_interference = long_rise - rim_gap);
    flat_lid(root_w = root_t - rim_t, root_h = layers_up(4.5),
             long_rise = long_rise, long_span = rib_span);
}
