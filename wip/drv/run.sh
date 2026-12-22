#!/bin/bash
# run.sh <repo> <outdir> <tag> <shots...>: one Godot run with its own user data
repo=$1; out=$2; tag=$3; shift 3
mkdir -p $out /tmp/xdg-$tag
cd $repo && XDG_DATA_HOME=/tmp/xdg-$tag timeout ${T:-570} xvfb-run -a -s "-screen 0 2608x2608x24" ~/godot/godot --path . --rendering-driver opengl3 --resolution 1200x2608 --script /tmp/drv/win.gd -- $out --phone "$@" > $out/log-$tag.txt 2>&1
echo "$tag: exit $? $(grep -c '^saved' $out/log-$tag.txt) saved"; grep -m5 "SCRIPT ERROR\|Parse Error" $out/log-$tag.txt
