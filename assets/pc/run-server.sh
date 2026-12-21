#!/bin/sh
# Runs the Cloeverden server without a window and starts it again when it crashes
# (backlog 2p item 2). Put it beside the game (the release has it there) and run
#   ./run-server.sh [--port N] [--world <folder>] [--tunnel] ...
# with the server's usual options (README "A server without a screen"). The server's log
# goes to the terminal and to logs/server.log (the KEEP_LOGS runs before as server.1.log,
# server.2.log, ..., the newest first); the restarts are in logs/restarts.log. The server's
# "stop" (or Ctrl+C) ends it for good; when it could not start (the port taken, the world
# not opened: exit code 2) it is not started again either; after a crash it starts again
# in RESTART_WAIT seconds, unless it crashed QUICK_TRIES times in a row within
# QUICK_SECONDS of its start.
RESTART_WAIT=${RESTART_WAIT:-5}
QUICK_SECONDS=${QUICK_SECONDS:-60}
QUICK_TRIES=${QUICK_TRIES:-5}
KEEP_LOGS=${KEEP_LOGS:-5}

here=$(cd "$(dirname "$0")" && pwd) || exit 1
game=${GAME:-}
if [ -z "$game" ]; then
	for f in "$here"/*.x86_64; do
		[ -x "$f" ] && game=$f && break
	done
fi
if [ -z "$game" ]; then
	echo "run-server.sh: the game (*.x86_64) is not beside this script" >&2
	exit 1
fi
mkdir -p "$here/logs"
note() {
	line="[$(date '+%Y-%m-%d %H:%M:%S')] $1"
	echo "$line"
	echo "$line" >> "$here/logs/restarts.log"
}
# The last run's log becomes server.1.log, the older ones one further, the oldest goes.
shift_logs() {
	i=$KEEP_LOGS
	while [ "$i" -gt 1 ]; do
		p=$((i - 1))
		[ -f "$here/logs/server.$p.log" ] && mv -f "$here/logs/server.$p.log" "$here/logs/server.$i.log"
		i=$p
	done
	[ -f "$here/logs/server.log" ] && mv -f "$here/logs/server.log" "$here/logs/server.1.log"
}
trap 'note "stopped by a signal"; exit 130' INT TERM

quick=0
while :; do
	shift_logs
	note "starting the server"
	started=$(date +%s)
	"$game" --headless --log-file "$here/logs/server.log" -- --server "$@"
	code=$?
	case $code in
	0)
		note "the server stopped"
		exit 0 ;;
	2)
		note "the server could not start (see logs/server.log); not starting it again"
		exit 2 ;;
	130 | 143)
		note "the server was stopped by a signal"
		exit "$code" ;;
	esac
	if [ $(($(date +%s) - started)) -lt "$QUICK_SECONDS" ]; then
		quick=$((quick + 1))
	else
		quick=1
	fi
	if [ "$quick" -ge "$QUICK_TRIES" ]; then
		note "the server crashed (exit code $code) $quick times in a row right after its start; giving up"
		exit "$code"
	fi
	note "the server crashed (exit code $code); starting it again in $RESTART_WAIT s"
	sleep "$RESTART_WAIT"
done
