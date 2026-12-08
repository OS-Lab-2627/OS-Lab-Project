#!/usr/bin/env bash
# Fake Monitor for Student A. Prints the events A produced, so A can check
# the format without waiting for a partner.
[ -f state/events.log ] || { echo "no state/events.log yet"; exit 0; }
echo "stub monitor: events A has written so far"
n=0
while IFS='|' read -r ts type file total acc rej detail; do
  [ -z "$type" ] && continue
  n=$((n+1))
  printf '  %-16s %-18s total=%-4s acc=%-4s rej=%-4s %s\n' "$type" "$file" "$total" "$acc" "$rej" "$detail"
  case "$type" in
    RUN_START|RUN_END|FILE_OK|FILE_QUARANTINED|SCHEMA_DRIFT|FILE_EMPTY) ;;
    *) echo "    ^^ WARNING: '$type' is not one of the six allowed event types" ;;
  esac
done < state/events.log
echo "stub monitor: $n line(s) read"
