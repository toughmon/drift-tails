#!/usr/bin/env bash
# 모든 시험을 한 번에. 짧은 시험 셋을 동시에 돌린 다음, 네 트랙 주행 시험을 한다.
# 사용: GODOT=godot tests/run_all.sh
cd "$(dirname "$0")/.." || exit 1
export GODOT="${GODOT:-godot}"
OUT="$(mktemp -d)"
bad=0
for name in test_input test_items test_flow; do
	(timeout 180 "$GODOT" --headless --path . --fixed-fps 60 --script "res://tests/$name.gd" > "$OUT/$name.log" 2>&1; echo $? > "$OUT/$name.code") &
done
wait
for name in test_input test_items test_flow; do
	echo "== $name"
	grep -E "통과|실패|^[가-힣]" "$OUT/$name.log"
	[ "$(cat "$OUT/$name.code")" = 0 ] || bad=1
	# 시험이 통과해도 스크립트 오류가 있으면 실패다
	if grep -E "SCRIPT ERROR|^ERROR" -A3 "$OUT/$name.log" | grep -vE "still in use|resource.cpp" | grep -E "ERROR" -A3; then bad=1; fi
done
echo "== 주행"
tests/run_sims.sh || bad=1
exit $bad
