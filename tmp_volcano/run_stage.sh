#!/bin/bash
# run_stage.sh <slot> <out> <names...>
cd /home/user/cloeverden
XDG_DATA_HOME=/tmp/xdg$1 timeout 170 xvfb-run -a -s "-screen 0 1280x860x24" ~/godot/godot --path . --rendering-driver opengl3 --resolution ${RES:-1280x720} --fixed-fps 30 --script res://tmp_volcano/stage.gd -- /tmp/shots/$2 "${@:3}" > /tmp/$2-$1.log 2>&1
