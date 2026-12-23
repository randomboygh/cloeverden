#!/bin/bash
# run.sh <shot> <frames> <every> [resolution] [more args]: films into /tmp/w/film_out/<shot>
RES=${4:-1280x720}
rm -rf /tmp/w/film_out/$1; mkdir -p /tmp/w/film_out
cd /tmp/w/film
FRAMES=$2 EVERY=$3 XDG_DATA_HOME=/tmp/w/xf_$1 timeout 560 xvfb-run -a -s "-screen 0 ${RES}x24" ~/godot/godot --path /tmp/w/film --rendering-driver opengl3 --resolution $RES --fixed-fps 30 --script /tmp/w/film_src/film.gd -- /tmp/w/film_out --shots /tmp/w/film_src/shots.gd $5 $1 > /tmp/w/film_out/$1.log 2>&1
grep -c . /tmp/w/film_out/$1.log; grep -v "^SOUND" /tmp/w/film_out/$1.log | tail -${TAIL:-12}
