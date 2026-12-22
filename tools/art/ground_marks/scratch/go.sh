#!/bin/bash
# go.sh <repo> <outdir> <tag> shots...
repo=$1; out=$2; tag=$3; shift 3
export XDG_DATA_HOME=/tmp/work/xdg-$tag
mkdir -p $XDG_DATA_HOME $out
cd $repo
timeout 170 xvfb-run -a -s "-screen 0 ${SIZE:-1280x720}x24" ~/godot/godot --path . --rendering-driver opengl3 --resolution ${SIZE:-1280x720} --fixed-fps 30 --script /tmp/work/fast.gd -- $out "$@" > /tmp/work/log-$tag.txt 2>&1
grep -E "SCRIPT ERROR|SHADER ERROR|Parse Error|^saved|error" /tmp/work/log-$tag.txt | sort | uniq -c | head -${LINES_MAX:-14}
