#!/usr/bin/env bash
# 流量テストの G-code を作る。models/calibration/calib_flow.scad のブロックを、流量の増減 (%) をラベルにして
# 並べてスライスし、ブロックごとに押し出し量を (1 + 増減/100) 倍にする。
#   tools/flow_test.sh <out.gcode> [増減% ...]      (既定: -20 -15 -10 -5 0 5 10 15 20)
#   FILAMENT=matte_pla tools/flow_test.sh out/calib_flow_test.gcode -8 -6 -4 -2 0
# 刷ったら最上面がいちばんきれいなブロックを選び、そのフィラメントの filament_flow_ratio に
# (1 + 増減/100) を掛けた値を新しい流量にする。
set -euo pipefail

out=$1; shift
steps=("$@")
[[ ${#steps[@]} -gt 0 ]] || steps=(-20 -15 -10 -5 0 5 10 15 20)

ORCA=${ORCA:-orca-slicer}
OPENSCAD=${OPENSCAD:-openscad}
PROFILE_DIR=$(realpath "${PROFILE_DIR:-profiles/orca}")
FILAMENT=${FILAMENT:?FILAMENT にフィラメント名を指定してください (profiles/orca/filaments/<名前>.json)}
filament_json=$PROFILE_DIR/filaments/$FILAMENT.json
[[ -f $filament_json ]] || { echo "no such filament preset: $filament_json" >&2; exit 1; }
tools=$(dirname "$(realpath "$0")")
model=$(realpath models/calibration/calib_flow.scad)

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# 増減 % → オブジェクト名 (calib_flow_m05 など) とラベル (-5 など)
stls=() rules=()
for s in "${steps[@]}"; do
    if (( s < 0 )); then name=$(printf 'calib_flow_m%02d' $(( -s ))); label=$s
    else name=$(printf 'calib_flow_p%02d' "$s"); label=$([[ $s == 0 ]] && echo 0 || echo "+$s"); fi
    "$OPENSCAD" --backend=manifold -D "label=\"$label\"" -o "$work/$name.stl" "$model" 2>/dev/null
    stls+=("$work/$name.stl")
    rules+=("$name:$(python3 -c "print(1 + $s / 100)")")
done

if ! (cd "$work" && "$ORCA" --datadir "$work/data" \
        --load-settings "$PROFILE_DIR/machine.json;$PROFILE_DIR/process.json" \
        --load-filaments "$filament_json" \
        --arrange 1 --orient 0 --slice 0 --outputdir "$work/out" "${stls[@]}") \
        >"$work/log.txt" 2>&1; then
    grep -v libexpat "$work/log.txt" >&2 || true
    echo "slice failed" >&2
    exit 1
fi

python3 "$tools/gcode_object_flow.py" "$work/out/plate_1.gcode" "$out" "${rules[@]}"
grep -m1 '^; filament_flow_ratio' "$out" || true
grep -m1 '^; estimated printing time' "$out" || true
grep -m1 '^; total filament used \[g\]' "$out" || true
