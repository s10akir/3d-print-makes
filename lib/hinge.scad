// プリントインプレイスの蝶番 (平置きで刷ったまま回る, サポート不要)。
//
// 軸は Y 方向で X=0, 高さ Z=hinge_r。長さを奇数個の節に分け、A 側 (X<0, 両端の節) と
// B 側 (X>0) の節を交互に並べる。A の節の端から 45° の円錐が出て、隣の B の節の円錐穴に入るので、
// 軸を別に通さなくても抜けない。B 側を上へ 180° 倒すと A 側の上 (高さ 2 × hinge_r) に重なる。
// 板は X = ±(hinge_r + gap) から外側に付ける (使い方は models/examples/hinge_demo.scad)。
//
// 実測 (0.6mm ノズル, 0.3mm 層, 2026-11-07〜09):
// - すき間 0.3: 滑らか / 0.45: ゆるすぎ (板 0.6mm)
// - すき間 0.2: 滑らか → 既定値。長さ 175mm でも全体がスムーズに回る。短いもの (40mm) は倒した角度で
//   止まるくらいの硬さだが、175mm では自力で角度を保たないゆるさになる
// - すき間 0.15: 最初は固着するが、力を入れればきれいに剥がれ、0.2 より硬く滑らか
// - すき間 0.1: 剥がすのに苦労し、剥がしてもかなり硬い
// 固着した節を剥がすときは板の付け根をひねるので、付け根は厚い帯 (6 層 1.8mm × 幅 6mm ほど) にする。
// 1 層の板を折り曲げるリビングヒンジは PLA だと 2 回で白化したので使えない。

hinge_r    = 4;    // 節の半径 (= 軸の高さ)
hinge_cone = 1.2;  // 節の外周から円錐の付け根までの肉厚
hinge_gap  = 0.2;  // 節どうし・円錐・相手の板とのすき間

// 板の付け根から軸までの距離 (板は X = ±hinge_leaf_x から外側)
function hinge_leaf_x(gap = hinge_gap) = hinge_r + gap;

// 節の断面 (XZ 平面, side = -1: A 側 / +1: B 側)。
// 軸のまわりの円 + 自分側の板へ降りる腕 + 反対側の下を 45° で切ったしずく形 (サポート不要)。
module _knuckle_profile(side, gap) {
    r = hinge_r;
    hull() {
        translate([0, r]) circle(r = r, $fn = 48);
        translate([side * (r + gap + 0.01), 0]) square([0.01, 0.01], center = false);
        translate([-side * r * (sqrt(2) - 1), 0]) square(0.01, center = true);
    }
}

// 蝶番の片側 (side = -1: A 側 / +1: B 側)。長さ length (Y = 0〜length) を nseg 節 (奇数) に分ける。
// 両側を同じ引数で呼ぶと 1 組になる。
module hinge_half(side, length, nseg, gap = hinge_gap) {
    assert(nseg % 2 == 1, "節の数は奇数 (両端が A 側)");
    s  = (length - (nseg - 1) * gap) / nseg;  // 節 1 つの長さ
    rb = hinge_r - hinge_cone;                // 円錐の付け根の半径 (45° なので高さも同じ)
    k  = gap * sqrt(2);                       // 斜面に垂直なすき間を gap にする半径の上乗せ
    assert(s > rb + k + 2, "節が短すぎて円錐が入らない");
    for (i = [0 : nseg - 1]) {
        y0 = i * (s + gap);
        owner = i % 2 == 0 ? -1 : 1;
        if (owner == side) difference() {
            union() {
                translate([0, y0 + s, 0]) rotate([90, 0, 0])
                    linear_extrude(s) _knuckle_profile(side, gap);
                // A の節: 隣が B なら端から円錐を出す
                if (side == -1) {
                    if (i > 0)        _cone_at(y0, -1, rb);
                    if (i < nseg - 1) _cone_at(y0 + s, 1, rb);
                }
            }
            // B の節: 両隣の A の円錐を受ける穴 (すき間ぶん大きい)
            if (side == 1) {
                _cone_at(y0 - gap, 1, rb + k);
                _cone_at(y0 + s + gap, -1, rb + k);
            }
        }
    }
}

// 蝶番 1 組 (A 側と B 側)
module hinge(length, nseg, gap = hinge_gap) {
    for (side = [-1, 1]) hinge_half(side, length, nseg, gap);
}

// Y = y の面から dir 方向 (+1/-1) に伸びる 45° の円錐 (付け根の半径 rb)
module _cone_at(y, dir, rb) {
    translate([0, y, hinge_r]) rotate([dir > 0 ? -90 : 90, 0, 0])
        cylinder(r1 = rb, r2 = 0, h = rb, $fn = 48);
}
