// 長辺を支えると蓋が抜けなくなったため、蓋の縁のすぐ奥を両端まで補強。
// 外寸とスナップ形状は初版と同じ。天面を下にしてブリムなしで刷る。
include <lib/flat.scad>

extra = walls(6) - wall;      // 補強の中央で合計 6 ライン分
slope = layers_up(extra);     // 45° 以下の張り出しとし、反対側も紙が通るように傾斜
band = layers_up(4.2);        // 厚さが一定の区間
clearance = layers_up(1.2);   // 組立時の蓋の縁と補強とのすき間
z_end = body_h - rim_h - clearance;
z_start = z_end - 2*slope - band;
assert(extra > 0 && z_start > plate && z_end < body_h - rib_z - receiver_bead);
echo(band_wall = wall + extra, clear_depth = inner.y - 2*extra);

flat_body();
both_sides() translate([0, inner.y/2, z_start]) rotate([0, 0, 90])
    profile([[0.2, 0], [0, 0], [-extra, slope], [-extra, slope + band],
             [0, 2*slope + band], [0.2, 2*slope + band]], inner.x + wall);
