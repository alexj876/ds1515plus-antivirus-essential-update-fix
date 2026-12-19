#!/bin/sh
set -eu

BASE=/volume1/Automation/ClamAV
PYTHON="$BASE/venv/bin/python"
CONFIG="$BASE/config/config.json"
DB="$BASE/database"
LOGDIR="$BASE/logs/scripts"
SIGTOOL=/var/packages/AntiVirus/target/engine/clamav/bin/sigtool
CLAMSCAN=/var/packages/AntiVirus/target/engine/clamav/bin/clamscan
LOCK="$BASE/update.lock"

mkdir -p "$LOGDIR"

exec 9>"$LOCK"
if ! /bin/flock -n 9; then
    echo "Another ClamAV update is already running."
    exit 1
fi

LOG="$LOGDIR/update-$(date +%Y%m%d-%H%M%S).log"
exec >>"$LOG" 2>&1

echo "=== ClamAV update started: $(date) ==="

if ! "$PYTHON" -m cvdupdate update -c "$CONFIG"; then
    echo "ERROR: cvdupdate failed."
    exit 1
fi

for FILE in main.cvd daily.cvd bytecode.cvd; do
    echo "Verifying $FILE"
    test -s "$DB/$FILE" || {
        echo "ERROR: Missing or empty $FILE"
        exit 1
    }
    "$SIGTOOL" --info "$DB/$FILE" || {
        echo "ERROR: Verification failed for $FILE"
        exit 1
    }
done

echo "Testing ClamAV engine compatibility"
"$CLAMSCAN" --database="$DB" /etc/hosts || {
    echo "ERROR: ClamAV compatibility test failed."
    exit 1
}

echo "SUCCESS: Definitions updated and verified."
echo "=== Finished: $(date) ==="

TARGET=/var/packages/AntiVirus/target/engine/clamav/var/lib
IMPORTER=/var/packages/AntiVirus/target/bin/synoavscan
WEBAPI=/usr/syno/bin/synowebapi
TMPBASE=/var/packages/AntiVirus/tmp
FILES="main.cvd daily.cvd bytecode.cvd"

get_version() {
    INFO=$("$SIGTOOL" --info "$1") || return 1
    printf "%s\n" "$INFO" | grep -q "^Verification OK" || return 1
    VERSION=$(printf "%s\n" "$INFO" | awk '/^Version:/ {print $2}')
    case "$VERSION" in
        ""|*[!0-9]*) return 1 ;;
    esac
    printf "%s\n" "$VERSION"
}

is_idle() {
    if pidof synoavscan synoavdscan freshclam clamscan clamd >/dev/null 2>&1; then
        return 1
    fi
    "$WEBAPI" --exec api=SYNO.AntiVirus.General method=get_sys_info version=1 |
        "$PYTHON" -c '
import sys,json
s=sys.stdin.read()
d=json.loads(s[s.index("{"):])
sys.exit(0 if d.get("success") and d.get("data",{}).get("sysStatus") in ("secure","completed","danger","infected") else 1)
'
}

echo "=== Deployment check: $(date) ==="

CHANGED=0

for FILE in $FILES; do
    NEW=$(get_version "$DB/$FILE") || exit 1
    OLD=$(get_version "$TARGET/$FILE") || exit 1

    echo "$FILE: installed=$OLD source=$NEW"

    if [ "$NEW" -lt "$OLD" ]; then
        echo "ERROR: Downgrade rejected for $FILE"
        exit 1
    fi

    if ! cmp -s "$DB/$FILE" "$TARGET/$FILE"; then
        if [ "$NEW" -eq "$OLD" ]; then
            echo "ERROR: Same version but different content: $FILE"
            exit 1
        fi
        CHANGED=1
    fi
done

if [ "$CHANGED" -eq 0 ]; then
    echo "SUCCESS: Installed definitions already match source."
    echo "=== Deployment finished: $(date) ==="
    exit 0
fi

if ! is_idle; then
    echo "DEFERRED: Antivirus is busy or unavailable."
    exit 1
fi

umask 077
BACKUP=$(mktemp -d "$BASE/backup/deploy-$(date +%Y%m%d-%H%M%S).XXXXXX")

for FILE in $FILES; do
    cp -p "$TARGET/$FILE" "$BACKUP/$FILE"
    cmp "$TARGET/$FILE" "$BACKUP/$FILE"
done

echo "Backup verified: $BACKUP"

STAGE=$(mktemp -d "$TMPBASE/update-source.XXXXXX")

for FILE in $FILES; do
    cp "$DB/$FILE" "$STAGE/$FILE"
    cmp "$DB/$FILE" "$STAGE/$FILE"
    chown Antivirus:Antivirus "$STAGE/$FILE"
    chmod 600 "$STAGE/$FILE"
done

chown Antivirus:Antivirus "$STAGE"
chmod 700 "$STAGE"

if ! is_idle; then
    echo "DEFERRED: Antivirus became busy."
    exit 1
fi

echo "Starting Synology local update"

if ! "$IMPORTER" --local-update "$STAGE"; then
    echo "ERROR: Local update command failed."
    echo "Recovery backup: $BACKUP"
    exit 1
fi

COUNT=0
while [ "$COUNT" -lt 60 ]; do
    sleep 5
    if [ ! -d "$STAGE" ] && is_idle; then
        break
    fi
    COUNT=$((COUNT + 1))
done

if [ "$COUNT" -ge 60 ]; then
    echo "ERROR: Import completion not confirmed."
    echo "Recovery backup: $BACKUP"
    exit 1
fi

for FILE in $FILES; do
    if ! cmp -s "$DB/$FILE" "$TARGET/$FILE"; then
        echo "ERROR: Installed file mismatch: $FILE"
        echo "Recovery backup: $BACKUP"
        exit 1
    fi
    echo "VERIFIED: $FILE"
done

"$CLAMSCAN" --database="$TARGET" /etc/hosts

"$WEBAPI" --exec api=SYNO.AntiVirus.General method=get_sys_info version=1

echo "SUCCESS: Definitions deployed and verified."
echo "=== Deployment finished: $(date) ==="
