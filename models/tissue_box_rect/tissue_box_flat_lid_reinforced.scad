// 底蓋初版で長辺の縁が底板から帯状に剥離。長辺 2 本の内側だけを補強。
// 根元は 5 ライン相当の幅から 12 層かけて 2 ラインへ戻す。
include <lib/flat.scad>

flat_lid(root_w = walls(5) - rim_t, root_h = layers_up(3.6));
