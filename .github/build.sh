#!/bin/bash
# Runs a build or a test and, if it fails, copies the reason into a note on the run page.
"$@" 2>&1 | tee build.log
code=${PIPESTATUS[0]}
[ "$code" = 0 ] && exit 0
reason=$(grep -nE -A6 "FAILURE:|What went wrong|^e: |error:|Error:|ERROR|\\*\\* BUILD FAILED|EXCEPTION CAUGHT|\[E\]" build.log | cut -c1-400 | head -70)
[ -n "$reason" ] || reason=$(tail -40 build.log | cut -c1-400)
reason=${reason//'%'/'%25'}; reason=${reason//$'\n'/'%0A'}
echo "::error title=Build failed::$reason"
exit $code
