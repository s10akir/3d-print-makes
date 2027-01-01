// マグネットシート 1 枚分の貼付面と上端の 45° 斜面を、実物と同じ向きで刷る。
// 両端の側壁を少し残して自立させる。手前 (-Y) が底面の外側。
include <lib/tissue_box_rect.scad>

margin = layers_up(2.1);
foot = wall + sheet.z + 8;
seat_center = plate + (inner.x - sheet_pitch) / 2;
// 切り出し位置を積層ピッチに揃え、本体と斜面の層位置を合わせる。
z_min = floor((seat_center - seat.x/2 - margin) / layer_height) * layer_height;
z_max = layers_up(seat_center + seat.x/2 + sheet.z + margin);
assert(z_min >= plate && z_max < seat_center + sheet_pitch - seat.x/2);

translate([0, -bottom - foot/2, -z_min]) intersection() {
    rect_tray();
    translate([-section.x/2 - 1, bottom - 1, z_min])
        cube([section.x + 2, foot + 1, z_max - z_min]);
}
