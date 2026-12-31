#!/bin/bash
# builds the bench driver: machin emit-c then gcc -O3
set -e
cat uuid.src umain.src > uu.src
machin build uu.src --emit-c 2>/dev/null | sed 's/\bunix\b/unix_/g' > /tmp/uu-build.c
gcc -O3 -march=native -o uu /tmp/uu-build.c -lm
echo built ./uu
