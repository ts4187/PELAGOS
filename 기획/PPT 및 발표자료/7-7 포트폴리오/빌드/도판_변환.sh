#!/bin/bash
# 도판_생성.cjs가 만든 SVG를 크롬 헤드리스로 PNG로 뽑는다(네 장씩 동시에).
# 실행: bash 도판_변환.sh <SVG 폴더> <PNG 출력 폴더>
set -e
export CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
mkdir -p "$2"
export SRC="$(cd "$1" && pwd)" DST="$(cd "$2" && pwd)"
one() {
  n=$(basename "$1" .svg)
  case "$n" in emblem_*) size=900,900 ;; *) size=1920,720 ;; esac
  prof=$(mktemp -d)
  { printf '<meta charset="utf-8"><body style="margin:0;overflow:hidden">'; cat "$1"; } > "$prof/p.html"
  perl -e 'alarm 60; exec @ARGV' "$CHROME" --headless=new --disable-gpu --hide-scrollbars --no-first-run --user-data-dir="$prof/u" \
    --force-device-scale-factor=1.5 --window-size=$size --screenshot="$DST/$n.png" "file://$prof/p.html" >/dev/null 2>&1 || true
  [ -s "$DST/$n.png" ] && echo "완료 $n" || echo "실패 $n"
}
export -f one
find "$SRC" -name '*.svg' -print0 | xargs -0 -n1 -P4 bash -c 'one "$0"'
