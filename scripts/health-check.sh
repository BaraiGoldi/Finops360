#!/usr/bin/env bash

# FinOps360 Server Health Check
# Version: 1.0.0
# Authors: Hridayesh and Goldi

set -u
set -o pipefail

# Configurable warning thresholds
LOAD_WARN="${LOAD_WARN:-100}"
MEM_WARN="${MEM_WARN:-80}"
DISK_WARN="${DISK_WARN:-80}"
INODE_WARN="${INODE_WARN:-80}"

HEALTH_URL="${HEALTH_URL:-http://127.0.0.1:8080/}"
EXPECTED_MARKER="${EXPECTED_MARKER:-<title>FinOps360 - Cloud & DevOps</title>}"

# Overall exit status
STATUS=0

log() {
    printf '%s [%s] %s\n' "$(date -Is)" "$1" "$2"
}

warn() {
    log "WARNING" "$1"

    if (( STATUS < 1 )); then
        STATUS=1
    fi
}

critical() {
    log "CRITICAL" "$1"
    STATUS=2
}

check_metric() {
    local name="$1"
    local value="$2"
    local threshold="$3"

    if [[ ! "$value" =~ ^[0-9]+$ ]]; then
        critical "Unable to measure $name"
    elif (( value >= threshold )); then
        warn "$name: ${value}% (threshold: ${threshold}%)"
    else
        log "OK" "$name: ${value}%"
    fi
}

# Validate threshold inputs
for threshold in "$LOAD_WARN" "$MEM_WARN" \
                 "$DISK_WARN" "$INODE_WARN"; do
    if [[ ! "$threshold" =~ ^(0|[1-9][0-9]{0,3})$ ]]; then
        critical "Invalid threshold: $threshold"
        exit 2
    fi
done

if (( MEM_WARN > 100 || DISK_WARN > 100 || INODE_WARN > 100 )); then
    critical "Memory, disk and inode thresholds must be 0-100"
    exit 2
fi

echo "========================================"
echo "       FinOps360 Health Report"
echo "========================================"

log "INFO" "Hostname: $(hostname)"
log "INFO" "Uptime: $(uptime -p)"

# 1. CPU load
CPU_COUNT=$(nproc)

LOAD_PERCENT=$(awk -v cores="$CPU_COUNT" '
    cores > 0 {
        printf "%.0f\n", ($1 / cores) * 100
    }
' /proc/loadavg)

check_metric "Normalized CPU load" \
    "$LOAD_PERCENT" "$LOAD_WARN"

# 2. Memory utilization
MEM_PERCENT=$(free -b | awk '
    $1 == "Mem:" && $2 > 0 {
        printf "%.0f\n", (($2 - $7) / $2) * 100
    }
')

check_metric "Memory utilization" \
    "$MEM_PERCENT" "$MEM_WARN"

# 3. Root filesystem utilization
DISK_PERCENT=$(df -P / | awk '
    NR == 2 {
        gsub(/%/, "", $5)
        print $5
    }
')

check_metric "Disk utilization" \
    "$DISK_PERCENT" "$DISK_WARN"

# 4. Inode utilization
INODE_PERCENT=$(df -Pi / | awk '
    NR == 2 {
        gsub(/%/, "", $5)
        print $5
    }
')

check_metric "Inode utilization" \
    "$INODE_PERCENT" "$INODE_WARN"

# 5. Nginx service status
if systemctl is-active --quiet nginx; then
    log "OK" "Nginx service is running"
else
    critical "Nginx service is not running"
fi

# 6. HTTP endpoint and content validation
if RESPONSE=$(curl -sS --max-time 5 \
    -w '\n%{http_code}' "$HEALTH_URL"); then

    HTTP_CODE="${RESPONSE##*$'\n'}"
    BODY="${RESPONSE%$'\n'*}"

    if [[ "$HTTP_CODE" != "200" ]]; then
        critical "HTTP endpoint returned $HTTP_CODE"

    elif [[ "$BODY" != *"$EXPECTED_MARKER"* ]]; then
        critical "HTTP 200 received but application content is incorrect"

    else
        log "OK" "HTTP 200 and application content verified"
    fi
else
    critical "Unable to connect to application endpoint"
fi

# 7. Final health status
echo "========================================"

case "$STATUS" in
    0) log "HEALTHY" "All health checks passed" ;;
    1) log "WARNING" "Resource thresholds exceeded" ;;
    2) log "CRITICAL" "One or more critical checks failed" ;;
esac

echo "========================================"

exit "$STATUS"
