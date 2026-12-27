#!/bin/bash
# play.sh <seat> <command...>
D=/private/tmp/claude-501/s/017947861862/scratchpad/play_llm; s=$1; shift; c="$*"
ask(){ n=${s}_$(date +%s)$RANDOM; printf %s "$1" > $D/in/$n.tmp; mv $D/in/$n.tmp $D/in/$n.txt; for i in $(seq 400); do [ -f $D/out/$n.txt ] && { cat $D/out/$n.txt; rm $D/out/$n.txt; echo; return; }; sleep 0.1; done; echo "no answer from the table"; }
if [ "$c" = wait ]; then for t in $(seq 100); do o=$(ask state); case "$o" in WAITING*) sleep 1;; *) echo "$o"; exit;; esac; done; echo "still waiting: run wait again"; else ask "$c"; fi
