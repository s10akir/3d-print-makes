// lib/hinge.scad の蝶番の見本。2 枚の板を蝶番でつないだまま刷る。
// 刷ったら板を手で反らして節の固着を剥がし、片方を倒して確かめる。
//
// 印刷: そのまま。サポート不要。
include <printer.scad>
include <hinge.scad>

/* [Demo] */
length  = 40;   // 蝶番の長さ (Y)
nseg    = 5;    // 節の数 (奇数)
gap     = 0.2;  // すき間 (lib/hinge.scad の実測を参照)
leaf_w  = 30;   // 板 1 枚の幅 (軸から外へ)
leaf_t  = 4 * layer_height;  // 板の厚さ
band_w  = 6;                 // 付け根の帯の幅 (固着を剥がすときに板が折れないように厚くする)
band_t  = 6 * layer_height;

/* [Hidden] */
$fn = 48;
x0 = hinge_leaf_x(gap);

hinge(length, nseg, gap);
for (side = [-1, 1]) mirror([side < 0 ? 1 : 0, 0, 0]) translate([x0, 0, 0]) {
    cube([leaf_w, length, leaf_t]);
    cube([band_w, length, band_t]);
}
