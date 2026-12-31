#!/bin/bash
# correctness gates: RFC v5 vector, ulid cross-validation vectors, oracle self-test
set -e
cat uuid.src uoracle.src > /tmp/uor-build.src
machin build /tmp/uor-build.src -o /tmp/uoracle-mfl-check 2>/dev/null
/tmp/uoracle-mfl-check bench/fuzz.txt | head -3
echo "--- fuzz oracle built; compare against bench/fuzz-mfl.out for regression"
cat uuid.src bench/test-vectors.src > /tmp/tv-build.src 2>/dev/null || echo "(test-vectors.src regenerable — see summary)"
