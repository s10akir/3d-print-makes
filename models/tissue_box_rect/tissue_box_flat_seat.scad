// 底蓋からシート 1 枚分の貼付面を切り出す。底蓋と同じくくぼみを下にして刷る。
// 実寸でブリッジの垂れを見て、粘着面の浮きとツライチを確認する。
include <lib/flat.scad>

translate([-sheet_pitch/2, 0, 0]) intersection() {
    flat_lid();
    translate([sheet_pitch/2, 0, 0])
        flat_plate([seat.x + 10, footprint.y + 2], lid_t);
}
