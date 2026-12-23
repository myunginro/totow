#!/bin/bash
# usage: run.sh name 'json'
cd /home/claude/kleinstaaten
PYTHONHASHSEED=0 python3 -m v9.run $3 6 "$2" 6000 > sweep/$1.txt 2>&1
