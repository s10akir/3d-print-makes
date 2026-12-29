// 流量 (押し出し量) を比べるためのブロック (OrcaSlicer の Flow rate Pass 1 と同じ考え方)。
//
// 同じブロックを流量を変えて何個か刷り、最上面がいちばん平らでなめらかな (筋の間にすき間がなく、
// 盛り上がりや波打ちもない) ものを選ぶ。流量の切り替えは G-code の後処理で行う
// (tools/flow_test.sh がラベル違いのブロックを並べてスライスし、ブロックごとに押し出し量を変える)。
//
// 印刷: そのまま。サポートなし。
include <printer.scad>

label = "0";  // 手前のつまみに浮き出させる文字 (流量の増減 %)

/* [Block] */
block   = [30, 30];             // ブロックの大きさ
block_h = 6 * layer_height;     // 高さ (最上面 3 層 + その下が見えるだけの厚み)
tab     = [30, 9];              // ラベルのつまみ (ブロックの手前)
tab_h   = 2 * layer_height;     // つまみの厚さ
text_h  = 2 * layer_height;     // 文字の高さ
text_sz = 6;                    // 文字の大きさ

cube([block.x, block.y, block_h]);
translate([0, -tab.y, 0]) {
    cube([tab.x, tab.y + 0.01, tab_h]);
    translate([tab.x / 2, tab.y / 2, tab_h - 0.01]) linear_extrude(text_h + 0.01)
        text(label, size = text_sz, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
}
