#!/usr/bin/env bash
# integrate.sh - put the two halves of a pair in one folder so they run together.
#
#   ./integrate.sh <collector-repo> <monitor-repo> [target-folder]
#
# Each half stays in its own repository. This only makes a scratch folder that
# contains both scripts and both sets of config, which is all they need to run
# side by side. Nothing is pushed anywhere.
set -e
A_REPO="${1:?usage: ./integrate.sh <collector-repo> <monitor-repo> [folder]}"
B_REPO="${2:?usage: ./integrate.sh <collector-repo> <monitor-repo> [folder]}"
DEST="${3:-demo}"
SECRETS="${4:-}"

rm -rf "$DEST"; mkdir -p "$DEST/_a" "$DEST/_b"
echo "Cloning the Collector half..."; git clone -q "$A_REPO" "$DEST/_a"
echo "Cloning the Monitor half...";  git clone -q "$B_REPO" "$DEST/_b"

cd "$DEST"
mkdir -p config intake

# Each role owns differently-named files, so they merge without clashing.
cp _a/collector.sh .                2>/dev/null || { echo "collector.sh not found in $A_REPO" >&2; exit 1; }
cp _b/monitor.sh   .                2>/dev/null || { echo "monitor.sh not found in $B_REPO"   >&2; exit 1; }
cp _a/config/collector.conf config/ 2>/dev/null || echo "note: no collector.conf"
cp _a/config/schema.conf    config/ 2>/dev/null || echo "note: no schema.conf"
cp _b/config/monitor.conf   config/ 2>/dev/null || echo "note: no monitor.conf"
cp _b/config/rules.conf     config/ 2>/dev/null || echo "note: no rules.conf"
# secrets.conf is gitignored, so it is NOT in the clone. Pass its path as $4,
# or copy it in yourself before running the monitor.
if [ -n "${SECRETS:-}" ] && [ -f "$OLDPWD/$SECRETS" ]
then cp "$OLDPWD/$SECRETS" config/secrets.conf; echo "Token file copied in."
fi
cp -r _a/intake/. intake/           2>/dev/null || true
chmod +x collector.sh monitor.sh

cat << 'NOTE'

Ready. Both halves are in this folder and share state/events.log.

  ./collector.sh        # Ayse's half: check the files
  cat state/events.log  # the handover file
  ./monitor.sh          # Berk's half: decide and alert

Drop another file into intake/ and run the two again.
The _a and _b folders are the original clones - look there if something is missing.
NOTE

if [ ! -f config/secrets.conf ]
then
cat << 'WARN'
Note: config/secrets.conf is not here, because it is gitignored and so is not
in the clone. The monitor will run and log its messages instead of sending them.
To send for real, copy your token file in:

  cp /path/to/secrets.conf config/

or re-run integrate.sh with the token file as a fourth argument.
WARN
fi
