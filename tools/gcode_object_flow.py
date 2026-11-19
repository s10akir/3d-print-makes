#!/usr/bin/env python3
"""G-code の押し出し量をオブジェクトごとに倍率で変える (流量テスト用)。

    tools/gcode_object_flow.py <in.gcode> <out.gcode> <名前の一部>:<倍率> ...

例: 名前に calib_flow_m10 を含むオブジェクトは 0.9 倍、calib_flow_p05 は 1.05 倍
    tools/gcode_object_flow.py in.gcode out.gcode calib_flow_m10:0.9 calib_flow_p05:1.05

EXCLUDE_OBJECT_START NAME=... 〜 EXCLUDE_OBJECT_END の間で、XY の移動を伴う正の押し出し
(G1/G2/G3 の E) だけを倍率倍する。リトラクト (負の E) と、移動を伴わない戻し (G1 E.8) は
そのまま残す。押し出しは相対 (M83) が前提。
"""
import re
import sys

E_RE = re.compile(r"(?<=\sE)(-?\d*\.?\d+)")


def main():
    argv = sys.argv[1:]
    if len(argv) < 3:
        sys.exit(__doc__)
    src, dst, rules = argv[0], argv[1], []
    for a in argv[2:]:
        key, sep, val = a.rpartition(":")
        if not sep:
            sys.exit(f"<名前の一部>:<倍率> で指定: {a}")
        rules.append((key, float(val)))

    text = open(src).read()
    if "\nM83" not in text:
        sys.exit("相対押し出し (M83) の G-code ではない")

    out, factor, counts = [], None, {k: 0 for k, _ in rules}
    for line in text.splitlines(keepends=True):
        if line.startswith("EXCLUDE_OBJECT_START"):
            name = line.split("NAME=", 1)[1].strip()
            factor = None
            for key, f in rules:
                if key in name:
                    factor = f
                    counts[key] += 1
                    break
        elif line.startswith("EXCLUDE_OBJECT_END"):
            factor = None
        elif factor is not None and re.match(r"G[123]\s", line) and (" X" in line or " Y" in line):
            code, sep, comment = line.partition(";")
            m = E_RE.search(code)
            if m and float(m.group(1)) > 0:
                e = float(m.group(1)) * factor
                code = code[:m.start()] + f"{e:.5f}" + code[m.end():]
                line = code + sep + comment if sep else code
        out.append(line)

    missing = [k for k, n in counts.items() if n == 0]
    if missing:
        sys.exit(f"該当するオブジェクトがない: {missing}")
    open(dst, "w").write("".join(out))
    for key, f in rules:
        print(f"{key}: x{f} ({counts[key]} 区間)")


if __name__ == "__main__":
    main()
