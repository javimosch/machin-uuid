#!/bin/bash
# machin-uuid round-7 race: fixed protocol, written before execution.
# 21 rounds per shape, alternating blood/mfl order per round (odd rounds blood-first,
# even rounds mfl-first), all pinned to core 5. ns/op medians decide.
# correctness gate: every run's checksum must match the canonical value for the shape
# (blood and mfl must produce the SAME checksum — bit-identical output).
set -u
cd /root/benchwork
BLOOD=/root/uuws/uubench-best
MFL=./uu-mfl
UU=/root/benchwork/uuids.txt
UL=/root/benchwork/ulids.txt
OUT=race7-rounds.json
echo '{"rounds":[' > $OUT
first=1
for round in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21; do
  for shape in parse roundtrip ulidparse ulidroundtrip v5; do
    n=2000000
    if [ "$shape" = "v5" ]; then n=500000; fi
    if [ $((round % 2)) -eq 1 ]; then order="blood mfl"; else order="mfl blood"; fi
    for who in $order; do
      if [ "$who" = blood ]; then bin=$BLOOD; else bin=$MFL; fi
      line=$(taskset -c 5 $bin $shape $n $UU $UL | head -1)
      flat=$(echo "$line" | tr '= ' '  ')
      ns=$(echo "$flat" | awk '{for(i=1;i<=NF;i++) if($i=="ns_per_op") print $(i+1)}')
      cs=$(echo "$flat" | awk '{for(i=1;i<=NF;i++) if($i=="checksum") print $(i+1)}')
      if [ $first -eq 1 ]; then first=0; else echo "," >> $OUT; fi
      printf '{"round":%d,"shape":"%s","who":"%s","ns":%s,"checksum":"%s"}' "$round" "$shape" "$who" "$ns" "$cs" >> $OUT
    done
  done
done
echo ']}' >> $OUT
echo DONE > race7.log
