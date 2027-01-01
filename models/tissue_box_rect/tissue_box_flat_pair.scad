// ブリムなし。初層補正後も部品間が狭いので、溶着に注意。
include <lib/flat.scad>

part_gap = 0.28;
pitch_x = footprint.y + part_gap;
assert(part_gap > 0 && pitch_x + footprint.y <= build_volume.x);
assert(footprint.x <= build_volume.y);
rotate([0, 0, 90]) {
    translate([0, pitch_x/2, 0]) flat_strong_lid();
    translate([0, -pitch_x/2, 0]) flat_body();
}
