#!/bin/bash
# run_card.sh <screens, comma separated> <outdir> [script]: the card's looks on those screens in one run.
export CARD=$1; out=$2; home=card-$1; scr=${3:-res://tools/draft_controls_card/run.gd}
export XDG_DATA_HOME=/tmp/xdg/$home XDG_CONFIG_HOME=/tmp/xdg/$home/config XDG_CACHE_HOME=/tmp/xdg/$home/cache
mkdir -p $XDG_DATA_HOME $XDG_CONFIG_HOME $XDG_CACHE_HOME $out
cd ${REPO:-/home/user/cloeverden}
timeout ${T:-400} xvfb-run -a -s "-screen 0 2608x2608x24" ~/godot/godot --path . --rendering-driver opengl3 --resolution 1200x1200 --fixed-fps 30 --script $scr -- $out --shots res://tools/draft_controls_card/shots.gd card > $out/log-$home.txt 2>&1
echo "exit $?" >> $out/log-$home.txt
