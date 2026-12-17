#!/bin/sh
# Runs every tools/test_*.lua against the repository and the full load check (sim.lua).
# Usage: sh tools/run_tests.sh   (set LUA= to your LuaJIT if it isn't "luajit" on PATH)
LUA=${LUA:-luajit}
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
failed=0
count=0
for test in "$here"/test_*.lua; do
	count=$((count + 1))
	name=$(basename "$test")
	if out=$(timeout 300 "$LUA" "$test" "$root" 2>&1); then
		echo "ok   $name"
	else
		failed=$((failed + 1))
		echo "FAIL $name"
		echo "$out" | grep -E "FAIL|rror" | head -n 8 | sed 's/^/     /'
	fi
done
if out=$(timeout 300 "$LUA" "$here/sim.lua" "$root" 2>&1) && echo "$out" | grep -q "missing:[[:space:]]*0"; then
	echo "ok   sim.lua (every pack loads, no missing texts)"
else
	failed=$((failed + 1))
	echo "FAIL sim.lua"
	echo "$out" | tail -n 8 | sed 's/^/     /'
fi
echo "$count test files and the load check: $failed failing"
[ "$failed" -eq 0 ]
