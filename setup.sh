#!/usr/bin/env bash
# setup.sh - run this ONCE, first thing, before you write any code.
#
#   ./setup.sh <your-student-id> <collector|monitor>
#
# It sets your repository up for your role, works out which dataset and
# thresholds are yours, and removes everything you do not need.
# Everyone in the class gets a different combination.
set -e

ID="${1:-}"
ROLE_IN="$(echo "${2:-}" | tr 'A-Z' 'a-z')"

case "$ID" in
    ''|*[!0-9]*) echo "Usage: ./setup.sh <your-student-id> <collector|monitor>" >&2; exit 1 ;;
esac
case "$ROLE_IN" in
    collector|a) ROLE=A ;;
    monitor|b)   ROLE=B ;;
    *) echo "Usage: ./setup.sh <your-student-id> <collector|monitor>" >&2
       echo "Second argument must be 'collector' or 'monitor'." >&2; exit 1 ;;
esac

if [ -f ROLE.txt ]
then
    echo "setup.sh has already been run in this repository:" >&2
    cat ROLE.txt >&2
    echo >&2
    echo "If this is wrong, tell your instructor. Do not re-run it." >&2
    exit 1
fi

VARIANT=$(( ID % 6 + 1 ))
SRC="variants/variant_$VARIANT"
[ -d "$SRC" ] || { echo "variant $VARIANT not found" >&2; exit 1; }

mkdir -p config stubs

if [ "$ROLE" = A ]
then
    cp -r "$SRC/intake" .
    cp "$SRC/config/collector.conf" config/
    cp "$SRC/config/schema.conf"    config/
    cp roles/stub_monitor.sh stubs/
    printf '#!/usr/bin/env bash\n# Your Collector goes here.\n' > collector.sh
    chmod +x collector.sh
    WHAT="intake/ (4 data files), config/collector.conf, config/schema.conf, collector.sh"
else
    cp "$SRC/config/monitor.conf" config/
    cp "$SRC/config/rules.conf"   config/
    cp roles/stub_collector.sh stubs/
    mkdir -p state; : > state/events.log
    printf '#!/usr/bin/env bash\n# Your Monitor goes here.\n' > monitor.sh
    chmod +x monitor.sh
    WHAT="config/monitor.conf, config/rules.conf, empty state/events.log, monitor.sh"
fi

rm -rf variants roles

cat > ROLE.txt << EOT
student_id=$ID
role=$ROLE
variant=$VARIANT
set_up_on=$(date +%Y-%m-%dT%H:%M:%S)
EOT

echo
echo "Done."
echo "  Student ID : $ID"
echo "  Role       : $([ "$ROLE" = A ] && echo 'Collector (A)' || echo 'Monitor (B)')"
echo "  Variant    : $VARIANT"
echo "  Placed     : $WHAT"
echo
if [ "$ROLE" = A ]
then
    echo "Your thresholds - these are yours alone, look at them now:"
    grep MAX_REJECT_RATE config/collector.conf
    grep '^2|age' config/schema.conf
    echo
    echo "Next:  head intake/export_01.csv     then start writing collector.sh"
else
    echo "Your rules are in config/rules.conf - look at them now."
    echo
    echo "Next:  ./stubs/stub_collector.sh bad     then  cat state/events.log"
    echo "That gives you a realistic event to react to, without your partner."
fi
echo
echo "Now commit:  git add -A && git commit -m 'setup' && git push"
