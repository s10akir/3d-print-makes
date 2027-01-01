// 短辺から詰め替えるケース。印刷座標 X = 奥行き、Y = 高さ、Z = 長手方向。
// 本体は閉じた短辺、蓋は外面を下に刷る。組立時は蓋の Z を反転する。
include <printer.scad>

inner = [220, 110, 65];  // 幅・奥行き・高さ。未開封パックの実測は 205 × 100 × 60
wall = walls(2);
plate = layers_up(wall);  // 両端の板は 4 層
opening = [150, 35];  // 取り出し口の全長と幅

// 底面の左右に 1 枚ずつ。厚さは貼り付け後（粘着層込み）の値。
sheet = [30, 100, 2.4];  // 粘着層込みの実測 2.25〜2.5 mm。深さは印刷時の Y 方向
sheet_pitch = 150;
seat = [sheet.x, sheet.y] + 2 * [fit_clearance, fit_clearance];

// 旧作の四隅が分かれた縁を応用。長辺の中央だけを掛け、短辺は位置決めに使う。
// 薄い本体壁を削らず、対向する突条を乗り越えて固定する。
rim_t = walls(2);
rim_h = layers_up(12);
corner_gap = 7;  // 各辺の端から角まで
guide_h = layers_up(3.6);
grip = 6;        // 短辺の指掛かりの半径

// 蓋の内面から奥に向かう距離。抜く側は 45°、挿入側は緩くする。
rib_span = 42;
side_span = 0;  // 短辺の指掛かりの両脇に設ける突条 1 本の長さ。0 なら長辺だけ
side_start = grip + 2;
rib_z = 9;
ramp = 0.6;
land = 0.6;
lead = 1.5;
bead = 0.3;  // 本体側の出っ張り
rim_gap = bead + fit_clearance;  // 装着後の縁と本体側突条のすき間を確保
bite = 0.25;  // 内壁を越えて掛かる量。蓋だけで調整できる (mm)

half_d = inner.y / 2;
half_h = inner.z / 2;
end = plate + inner.x;
section = [inner.y + 2 * wall, inner.z + 2 * wall + sheet.z];
bottom = -half_h - wall - sheet.z;
rise = fit_clearance + bite;
crest = rib_z + ramp;
rib_end = crest + land + lead;
test_l = layers_up(rim_h + 18);
assert(corner_gap > rim_t + fit_clearance && inner.z > 2 * corner_gap);
assert(rib_span > 0 && rib_span < inner.y - 2 * corner_gap);
assert(side_span >= 0 && side_start + side_span <= half_h - corner_gap);
assert(grip < half_h && guide_h < rim_h && rib_end <= rim_h && rim_h < inner.x);
assert(bite > 0 && bite < bead && rise <= min(ramp, lead));
assert(seat.y < inner.y && seat.x < sheet_pitch && min(sheet) > 0);
assert((inner.x - sheet_pitch - seat.x)/2 > rim_h + sheet.z);
assert(rim_gap + rim_t < corner_gap && rib_z > 2 * bead + land);
assert(opening.x > opening.y && opening.x < inner.x && opening.y < inner.y);

// XZ 断面を Y 方向へ押し出す
module profile(points, width) {
    rotate([90, 0, 0]) linear_extrude(width, center = true) polygon(points);
}

module both_sides() {
    for (a = [0, 180]) rotate([0, 0, a]) children();
}

// 本体と蓋に共通の突条位置。短辺は指掛かりと角を避ける。
module rib_positions(gap = 0) {
    both_sides() {
        rotate([0, 0, 90]) translate([half_h - gap, 0, 0]) children(0);
        if (side_span > 0)
            for (s = [-1, 1])
                translate([half_d - gap, s * (side_start + side_span/2), 0]) children(1);
    }
}

// 補充口から奥が +Z。挿入側は緩く、奥側は 45°。
function catch_shape(bead) = [[0.2, -land-2*bead], [-bead, -land], [-bead, 0], [0, bead], [0.2, bead]];

module catches(bead) {
    shape = catch_shape(bead);
    translate([0, 0, rib_z]) rib_positions() {
        profile(shape, rib_span);
        profile(shape, side_span);
    }
}

// 印刷時の上端だけ 45° で外面に戻し、100 mm のブリッジを避ける。
// シートの貼付面は全面が平ら。斜面はシートの範囲外。
module sheet_seats() {
    for (side = [-1, 1])
        translate([0, bottom, plate + (inner.x + side * sheet_pitch)/2])
            rotate([0, 0, 90])
                profile([[-1, -seat.x/2], [sheet.z, -seat.x/2],
                         [sheet.z, seat.x/2], [-1, seat.x/2 + sheet.z + 1]], seat.y);
}

// 取り出し口の両端を 45° に絞り、縦刷り時のブリッジを短くする。
module outlet() {
    r = opening.y / 2;
    l = opening.x / 2;
    c = r * 0.75;
    translate([0, half_h + wall / 2, plate + inner.x / 2])
        profile([[-r, -l+c], [-r+c, -l], [r-c, -l], [r, -l+c],
                 [r, l-c], [r-c, l], [-r+c, l], [-r, l-c]], wall + 2);
}

module rect_tray(test = false, catch_height = bead) {
    echo(inner = inner, outer = [end + plate, section.x, section.y]);
    if (max([section.x, section.y, end] - build_volume) > 0)
        echo("造形範囲を確認してください", build_volume);
    h = test ? test_l : end;
    difference() {
        translate([-section.x/2, bottom, 0]) cube([section.x, section.y, h]);
        translate([-half_d, -half_h, test ? -1 : plate]) cube([inner.y, inner.z, h + 2]);
        both_sides() translate([half_d, 0, h]) rotate([0, 90, 0])
            cylinder(r = grip, h = 2 * wall + 2, center = true, $fn = 64);
        if (!test) {
            outlet();
            sheet_seats();
        }
    }
    translate([0, 0, h]) mirror([0, 0, 1]) catches(catch_height);
}

// 縁の内側は根元を補強し、先端を面取りしてパックを巻き込みにくくする。
module rim_edge(span, h, root_w = 0.6, root_h = 0.6) {
    assert(root_w >= 0 && root_h > 0 && root_h < h-0.6);
    profile([[-rim_t-root_w, 0], [0, 0], [0, h], [-rim_t+0.45, h],
             [-rim_t, h-0.6], [-rim_t, root_h]], span);
}

function rib_shape(h) = [[-0.2, rib_z], [0, rib_z], [h, crest],
                                 [h, crest + land], [0, rib_end], [-0.2, rib_end]];

module short_edge(short_span, closed, recess) {
    if (recess > 0) {
        // 指掛かりの裏だけ縁をコの字に曲げる。板と四隅は切らない。
        assert(closed && grip + rim_t < side_start && recess > rim_t);
        difference() {
            rim_edge(short_span, rim_h);
            translate([-recess, -grip, -1])
                cube([recess + 1, 2 * grip, rim_h + 2]);
        }
        translate([-recess, 0, 0]) rim_edge(2 * (grip + rim_t), rim_h);
        for (y = [-grip - rim_t, grip])
            translate([-recess, y, 0]) cube([recess, rim_t, rim_h]);
    } else {
        rim_edge(short_span, closed ? rim_h : guide_h);
    }
}

// closed は短辺も長辺と同じ高さまで伸ばし、角で一体化する比較用。
module rect_cover(closed = false, recess = 0, side_rise = rise) {
    assert(closed || side_span == 0);
    // 4 辺で保持するときは短辺も長辺と同じ掛かり量にする。
    short_gap = side_span > 0 ? rim_gap : fit_clearance;
    short_span = inner.z - 2 * (closed ? rim_gap : corner_gap);
    long_span = inner.y - 2 * (closed ? short_gap : corner_gap);
    translate([-section.x/2, bottom, 0]) cube([section.x, section.y, plate]);
    translate([0, 0, plate]) {
        both_sides() {
            translate([half_d - short_gap, 0, 0]) {
                short_edge(short_span, closed, recess);
            }
            rotate([0, 0, 90]) translate([half_h - rim_gap, 0, 0])
                rim_edge(long_span, rim_h);
        }
        assert(side_rise > 0 && side_rise <= ramp);
        rib_positions(rim_gap) {
            profile(rib_shape(rise), rib_span);
            profile(rib_shape(side_rise), side_span);
        }
    }
}

// 縁の奥に指掛かりの半径分だけ残す。本体と突条の積層位置を揃える。
module snap_receiver(catch_height = bead) {
    cut_z = floor((end - rim_h - grip) / layer_height) * layer_height;
    assert(cut_z > plate && catch_height > rim_gap - rise);
    // 試験片では閉じた状態でも突条が縁を押す寸法を許す。
    assert(rib_z > 2 * catch_height + land && catch_height < half_h);
    translate([0, 0, -cut_z]) intersection() {
        rect_tray(catch_height = catch_height);
        translate([-section.x/2 - 1, bottom - 1, cut_z])
            cube([section.x + 2, section.y + 2, end - cut_z + 1]);
    }
}

// 縁の根元を残し、突条の中央をつなぐ桟で上下の縁が寄るのを抑える。
module snap_cover(closed = false) {
    margin = 3.5;  // 本体内壁から窓まで
    brace = walls(6);
    window_w = half_d - margin - brace/2;
    assert(window_w > 0 && margin > rim_gap + rim_t + 0.6);

    difference() {
        rect_cover(closed);
        both_sides() translate([brace/2, -half_h + margin, -1])
            cube([window_w, inner.z - 2*margin, plate + 2]);
    }
}
