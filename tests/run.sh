#!/bin/sh
# Every test and the preview pictures, in four parts side by side: sh tests/run.sh <folder with the game tables>
o=$(mktemp -d); bad=0
for p in rewards rest enchants shots; do (python tests/test_easypvp.py EasyPvP "$1" --part=$p > "$o/$p" 2>&1; echo $? > "$o/$p.code") & done; wait
for p in rewards rest enchants shots; do cut -c1-900 "$o/$p"; [ "$(cat "$o/$p.code")" = 0 ] || bad=1; done
rm -r "$o"; [ $bad = 0 ] && echo ALL PASSED; exit $bad
