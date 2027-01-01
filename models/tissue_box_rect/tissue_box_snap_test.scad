// 肉抜きした試験用の蓋と、補充口の短い試験片を一緒に刷る。蓋は外面、補充口は切断面が下。
// 指掛かりのある端から蓋を差し込む。厚い底面側に蓋の余白の広い方を合わせる。
include <lib/tissue_box_rect.scad>

spacing = section.y + 10;
assert(spacing + section.y <= build_volume.y);
translate([0, spacing/2, 0]) snap_receiver();
translate([0, -spacing/2, 0]) snap_cover();
