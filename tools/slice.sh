#!/usr/bin/env bash
# STL を profiles/orca のプリセットで G-code にスライスする
#   tools/slice.sh <model.stl> <out.gcode>
#   COPIES=9 tools/slice.sh ...   同じものを 9 個ベッドに並べて (自動配置) スライス
#   FILAMENT=rapid_pla_plus tools/slice.sh ...   profiles/orca/filaments/<FILAMENT>.json を使う
set -euo pipefail

ORCA=${ORCA:-orca-slicer}
PROFILE_DIR=${PROFILE_DIR:-profiles/orca}
in=$(realpath "$1") out=$2
COPIES=${COPIES:-1}
PROFILE_DIR=$(realpath "$PROFILE_DIR")
FILAMENT=${FILAMENT:?FILAMENT にフィラメント名を指定してください (profiles/orca/filaments/<名前>.json)}
filament_json=$PROFILE_DIR/filaments/$FILAMENT.json
[[ -f $filament_json ]] || { echo "no such filament preset: $filament_json" >&2; exit 1; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# 幅がベッドに近いモデルだけ、作業用の設定で自動ブリムを無効にする。
process=$PROFILE_DIR/process.json
if [[ ${NO_BRIM:-0} == 1 ]]; then
    python3 -c 'import json, sys
p = json.load(sys.stdin)
p["brim_type"] = "no_brim"
json.dump(p, sys.stdout)' < "$process" > "$work/process.json"
    process=$work/process.json
fi

# --datadir を一時ディレクトリにして GUI 側の設定に影響されないようにする
# 作業ディレクトリにログ (00000.log 等) を出すので一時ディレクトリで実行する
if ! (cd "$work" && "$ORCA" --datadir "$work/data" \
        --load-settings "$PROFILE_DIR/machine.json;$process" \
        --load-filaments "$filament_json" \
        --clone-objects "$COPIES" --arrange 1 --orient 0 --slice 0 --outputdir "$work/out" "$in") \
        >"$work/log.txt" 2>&1; then
    grep -v libexpat "$work/log.txt" >&2 || true
    [[ -f $work/out/result.json ]] && cat "$work/out/result.json" >&2
    echo "slice failed: $in" >&2
    exit 1
fi

mv "$work/out/plate_1.gcode" "$out"
grep -m1 '^; estimated printing time' "$out" || true
grep -m1 '^; total filament used \[g\]' "$out" || true
