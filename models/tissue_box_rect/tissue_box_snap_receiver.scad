// 初版の肉抜き蓋と比較する受け側だけの試験片。蓋と本体の共通寸法は変えない。
include <lib/tissue_box_rect.scad>

trial_bead = 0.75;  // 初版 0.30 mm では振動で脱落
echo(bite_per_side = trial_bead + rise - rim_gap, preload_mm = max(0, trial_bead - rim_gap));
snap_receiver(trial_bead);
