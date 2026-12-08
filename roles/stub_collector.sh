#!/usr/bin/env bash
# Fake Collector for Student B. Writes plausible events so B can work alone.
# Usage: ./stubs/stub_collector.sh [ok|bad|drift|empty]
mkdir -p state; T=$(date +%Y-%m-%dT%H:%M:%S); F=${2:-demo_$RANDOM.csv}
echo "$T|RUN_START|-|0|0|0|-" >> state/events.log
case "${1:-ok}" in
  ok)    echo "$T|FILE_OK|$F|20|18|2|rate=10" >> state/events.log ;;
  bad)   echo "$T|FILE_QUARANTINED|$F|20|6|14|rate=70;gate=20" >> state/events.log ;;
  drift) echo "$T|SCHEMA_DRIFT|$F|0|0|0|expected=4;found=5" >> state/events.log ;;
  empty) echo "$T|FILE_EMPTY|$F|0|0|0|-" >> state/events.log ;;
esac
echo "$T|RUN_END|-|20|18|2|files=1" >> state/events.log
echo "stub collector: wrote a '${1:-ok}' event for $F"
