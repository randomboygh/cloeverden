#!/bin/bash
# queue.sh <jobs>: the commands on stdin, at most <jobs> at once
xargs -P $1 -I{} bash -c '{}'
