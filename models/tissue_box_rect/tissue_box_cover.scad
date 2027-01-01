// 標準蓋。外面を下に刷る。受けの長辺は 78 mm のまま、蓋だけ中央 42 mm で留める。
include <lib/four_fit.scad>

rib_span = 42;
rect_cover(closed = true, recess = finger_recess, side_rise = 0.60);
