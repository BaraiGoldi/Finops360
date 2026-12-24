
#!/usr/bin/env bash

# FinOps360 Automated Health-Check Runner

set -u
set -o pipefail

export PATH="/usr/local/bin:/usr/bin:/bin"
umask 077

# Configuration
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)" || exit 2
HEALTH_SCRIPT="${SCRIPT_DIR}/health-check.sh"

REPORT_DIR="${HOME}/finops360-reports"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"

# Prepare report directory
if ! mkdir -p "$REPORT_DIR"; then
    echo "ERROR: Unable to create report directory" >&2
    exit 2
fi


# Prevent overlapping executions
LOCK_FILE="${REPORT_DIR}/.health-check.lock"

exec 9>"$LOCK_FILE" || exit 2

flock -n -E 75 9
LOCK_RESULT=$?

case "$LOCK_RESULT" in
    0)
        # Lock acquired successfully
        ;;
    75)
        echo "WARNING: Another health check is running."
        exit 75
        ;;
    *)
        echo "ERROR: Unable to acquire execution lock." >&2
        exit 2
        ;;
esac


# Create a unique report file
REPORT_FILE="$(mktemp "${REPORT_DIR}/health-${TIMESTAMP}-XXXXXX.log")" || exit 2


# Remove health reports that are at least 7 days old
if ! find "$REPORT_DIR" \
    -maxdepth 1 \
    -type f \
    -name 'health-*.log' \
    -mtime +6 \
    -delete >> "$REPORT_FILE" 2>&1
then
    echo "WARNING: Report retention cleanup failed." \
        >> "$REPORT_FILE"

    echo "WARNING: Report retention cleanup failed." >&2
fi


# Verify monitoring script
if [[ ! -x "$HEALTH_SCRIPT" ]]; then
    echo "ERROR: Health-check script missing or not executable" \
        >> "$REPORT_FILE"
    exit 2
fi

# Record execution metadata
{
    echo "========================================"
    echo "FinOps360 Automated Health Check"
    echo "========================================"
    echo "Started: $(date -Is)"
    echo "Executed by: $(whoami)"
    echo "Hostname: $(hostname)"
    echo
} > "$REPORT_FILE" || exit 2

# Execute monitoring script
"$HEALTH_SCRIPT" >> "$REPORT_FILE" 2>&1
RESULT=$?

# Record execution result
{
    echo
    echo "========================================"
    echo "Finished: $(date -Is)"
    echo "Exit code: $RESULT"

    case "$RESULT" in
        0) echo "Final status: HEALTHY" ;;
        1) echo "Final status: WARNING" ;;
        2) echo "Final status: CRITICAL" ;;
        *) echo "Final status: UNEXPECTED ERROR" ;;
    esac

    echo "========================================"
} >> "$REPORT_FILE" || exit 2

echo "Report generated: $REPORT_FILE"

exit "$RESULT"
