#!/bin/sh
# The release's server start script (assets/pc/run-server.sh, backlog 2p item 2) with a
# stand-in for the game: it starts a crashed server again, stops after a stop (exit 0) and
# after a failed start (exit 2), gives up after crashes right at the start, passes the
# options on and keeps the last runs' logs. Seconds, no Godot (the lint job).
set -u
script=$(cd "$(dirname "$0")/.." && pwd)/assets/pc/run-server.sh
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
failed=0
check() {
	if [ "$2" = "$3" ]; then
		echo "ok: $1"
	else
		echo "FAIL: $1: got "$2", expected "$3""
		failed=1
	fi
}
# A game that crashes the first $1 runs, then ends with code $2; it writes its options to
# its log file and counts its runs.
game() {
	cat > "$dir/game.x86_64" <<GAME
#!/bin/sh
n=\$(cat "$dir/count" 2>/dev/null || echo 0); n=\$((n + 1)); echo \$n > "$dir/count"
log=""
while [ \$# -gt 0 ]; do [ "\$1" = --log-file ] && log=\$2; shift; done
echo "run \$n" > "\$log"
[ \$n -le $1 ] && kill -SEGV \$\$
exit $2
GAME
	chmod +x "$dir/game.x86_64"
	rm -rf "$dir/count" "$dir/logs"
	cp "$script" "$dir/run-server.sh"
}
run() {
	RESTART_WAIT=0 QUICK_TRIES=3 KEEP_LOGS=2 "$dir/run-server.sh" --port 9 > "$dir/out.txt" 2>&1
	echo $?
}

game 2 0
check "crashed twice, then stopped: exit" "$(run)" 0
check "crashed twice, then stopped: runs" "$(cat "$dir/count")" 3
check "the newest log is the last run's" "$(cat "$dir/logs/server.log")" "run 3"
check "the run before is server.1.log" "$(cat "$dir/logs/server.1.log")" "run 2"
check "only KEEP_LOGS older logs" "$(ls "$dir/logs" | grep -c '^server')" 3
check "restarts noted" "$(grep -c 'crashed' "$dir/logs/restarts.log")" 2

game 0 2
check "failed start: exit" "$(run)" 2
check "failed start: not started again" "$(cat "$dir/count")" 1

game 99 0
check "crashes at the start: gives up" "$(run)" 139
check "crashes at the start: QUICK_TRIES runs" "$(cat "$dir/count")" 3

exit $failed
