#!/bin/sh
# usage: shoot.sh <out dir> [scene]
cd "$(dirname "$0")/../../.." && SHOT_DIR="$1" /Applications/Godot.app/Contents/MacOS/Godot --path . --resolution 1600x900 --quit-after 900 "${2:-res://map3d/fx/preview/preview.tscn}"
