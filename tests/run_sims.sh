#!/usr/bin/env bash
# 네 트랙에서 플레이어 봇을 동시에 돌리고 요약을 출력한다. 하나라도 실패하면 종료 코드 1.
# 사용: GODOT=godot tests/run_sims.sh ["good:2 kid:2 idle:1 wall:1 uturn:1 back:1"] ["lighthouse_coast maple_canyon"] [--hard]
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot}"
PLAN="${1:-good:2 kid:2 idle:1 wall:1 uturn:1 back:1}"
TRACKS="${2:-lighthouse_coast maple_canyon neon_overpass snow_lake}"
export LEVEL="${3:-}"   # --hard 면 난이도 "보통"
OUT="$(mktemp -d)"
JOBS=$(( ($(nproc) + 1) / 2 ))   # 코어 절반만 써서 PC 가 버벅이지 않게 한다
for track in $TRACKS; do
	for item in $PLAN; do
		for ((i = 0; i < ${item#*:}; i++)); do echo "$track ${item%:*} $i"; done
	done
done | xargs -P "$JOBS" -L 1 bash -c \
	'timeout 120 "$0" --headless --path . --fixed-fps 60 --script res://tests/sim_race.gd -- --track=$2 --bot=$3 --first=$4 $LEVEL > "$1/$2-$3-$4.log" 2>&1 || echo "FAILED $2 $3 #$4" >> "$1/failed"' "$GODOT" "$OUT"
cat "$OUT"/*.log | grep -vE '^$|Godot Engine|도착:|RESULT'
# 레이스가 끝까지 돌았어도 스크립트 오류가 있으면 실패다
if grep -hE "SCRIPT ERROR|^ERROR" -A3 "$OUT"/*.log | sort | uniq -c | sort -rn | head -20 | grep . ; then echo "스크립트 오류 발견"; exit 1; fi
if [ -f "$OUT/failed" ]; then cat "$OUT/failed"; exit 1; fi
echo "모두 통과"
