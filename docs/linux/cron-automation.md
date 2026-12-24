# FinOps360 Linux Monitoring and Cron Automation

## 1. Overview

FinOps360 implements automated server and application health monitoring using Bash scripting and Linux Cron on an Azure Ubuntu virtual machine.

The solution provides periodic health checks, standardized exit codes, timestamped reports, concurrent execution prevention and automated report retention.

## 2. Technology Stack

| Component | Technology |
|---|---|
| Cloud Platform | Microsoft Azure |
| Operating System | Ubuntu Linux |
| Scripting | Bash |
| Scheduler | Cron |
| Execution Locking | flock |
| Application Server | Nginx |
| System Logging | logger and journalctl |
| Version Control | Git and GitHub |

## 3. Monitoring Architecture

```mermaid
flowchart TD
    A[Cron Scheduler - Every 5 Minutes] --> B[Automation Wrapper]
    B --> C{Execution Lock Available}
    C -->|No| D[Skip Execution - Exit 75]
    C -->|Yes| E[Seven-Day Report Retention]
    E --> F[Bash Health Check]
    F --> G[Linux Resource Monitoring]
    F --> H[Nginx and HTTP Validation]
    G --> I[Timestamped Health Report]
    H --> I
    I --> J[Health Exit Code]
    B --> K[System Journal Messages]
```

## 4. Repository Structure

```text
scripts/
├── health-check.sh
└── run-health-check.sh

docs/linux/
├── linux-baseline.md
├── nginx-setup.md
├── incident-rca.md
└── cron-automation.md
```

## 5. Monitoring Checks

| Check | Default Threshold or Condition |
|---|---|
| Normalized one-minute CPU load | 100% |
| Memory utilization | 80% |
| Root filesystem utilization | 80% |
| Root filesystem inode utilization | 80% |
| Nginx service | Active |
| HTTP response | 200 OK |
| Application content | Expected HTML title |

Normalized CPU load is calculated relative to the number of logical CPUs. It is not the same as CPU utilization.

The monitoring thresholds can be overridden using environment variables.

## 6. Application Configuration

| Parameter | Value |
|---|---|
| Health endpoint | http://127.0.0.1:8080/ |
| Expected application title | FinOps360 - Cloud & DevOps |
| Execution account | devopsadmin |
| Monitoring interval | Five minutes |

## 7. Exit Code Standards

| Exit Code | Status | Description |
|---|---|---|
| 0 | Healthy | All checks passed |
| 1 | Warning | Resource warning threshold reached |
| 2 | Critical | Critical monitoring or wrapper setup failure |
| 75 | Skipped | Another wrapper execution holds the lock |

## 8. Script Deployment

Execute as the authorized non-root monitoring account from the project repository.

```bash
mkdir -p "$HOME/.local/lib/finops360"
chmod 700 "$HOME/.local/lib/finops360"

install -m 0750 scripts/health-check.sh \
"$HOME/.local/lib/finops360/health-check.sh"

install -m 0750 scripts/run-health-check.sh \
"$HOME/.local/lib/finops360/run-health-check.sh"
```

The stable deployment directory separates operational scripts from the Git development workspace.

Script changes must be explicitly redeployed after testing and approval.

## 9. Report Directory

```bash
mkdir -p "$HOME/finops360-reports"
chmod 700 "$HOME/finops360-reports"
```

Generated reports contain:

- Execution timestamp
- Hostname
- Execution user
- Resource monitoring results
- Application availability
- HTTP content validation
- Exit code
- Final health status

New report files are restricted to permission mode 600.

Operational reports are stored outside the Git repository.

## 10. Manual Validation

```bash
bash -n scripts/health-check.sh
bash -n scripts/run-health-check.sh

./scripts/health-check.sh
echo $?
```

Warning-condition test:

```bash
DISK_WARN=0 ./scripts/health-check.sh
echo $?
```

Critical-condition test:

```bash
EXPECTED_MARKER="INVALID_TEST" ./scripts/health-check.sh
echo $?
```

HTTP failure test:

```bash
HEALTH_URL="http://127.0.0.1:8080/nonexistent" \
./scripts/health-check.sh

echo $?
```

These tests simulate monitoring failures without intentionally disrupting the running application.

## 11. Cron Configuration

Verify Cron availability:

```bash
systemctl is-active cron
systemctl is-enabled cron
```

Edit the monitoring user's crontab:

```bash
crontab -e
```

Preserve existing unrelated jobs and configure one monitoring entry:

```cron
# FinOps360 automated health monitoring
*/5 * * * * /bin/bash -o pipefail -c '/home/devopsadmin/.local/lib/finops360/run-health-check.sh 2>&1 | /usr/bin/logger -t finops360-health'
```

Adjust the absolute path if deploying under a different Linux account.

The schedule executes at five-minute clock intervals, providing 288 scheduled executions per 24 hours of continuous VM operation.

## 12. Execution Locking

The automation wrapper uses a dedicated lock file:

```text
~/finops360-reports/.health-check.lock
```

The flock command prevents overlapping wrapper executions.

If the lock is already held, the wrapper skips execution and returns exit code 75.

The presence of the lock file alone does not indicate that a process currently holds the lock.

## 13. Report Retention

The wrapper automatically removes matching health reports that are at least seven completed 24-hour periods old.

Preview expired reports:

```bash
find "$HOME/finops360-reports" \
    -maxdepth 1 \
    -type f \
    -name 'health-*.log' \
    -mtime +6 \
    -print
```

The wrapper uses the same restricted selection with the delete action enabled.

Retention cleanup occurs during wrapper execution. A cleanup failure generates a warning while monitoring continues.

## 14. Monitoring Validation

Verify the registered schedule:

```bash
crontab -l
```

Inspect scheduled execution messages:

```bash
sudo journalctl -t finops360-health \
--since "15 minutes ago" --no-pager
```

Inspect generated reports:

```bash
ls -lht "$HOME/finops360-reports/"
```

The system journal records wrapper messages. Detailed health results and exit codes are stored in the individual report files.

Successful validation requires both scheduled execution evidence and inspection of the recorded health results.

## 15. Troubleshooting

| Problem | Investigation |
|---|---|
| Cron job not executing | Check service status and crontab |
| Script works manually but not in Cron | Check PATH, permissions and absolute paths |
| HTTP connection refused | Check listening sockets and application port |
| HTTP 200 with incorrect content | Check Nginx server blocks and expected content |
| Exit code 75 | Check concurrent wrapper execution |
| Reports accumulating | Review retention configuration |
| Deployed script differs from Git | Compare SHA-256 checksums |

For detailed incident analysis, refer to [Linux Incident RCA](incident-rca.md).

## 16. Security and Operational Practices

- Execute monitoring without root privileges.
- Restrict access to monitoring reports.
- Keep credentials and raw operational logs outside Git.
- Maintain a single scheduled monitoring job.
- Prevent concurrent executions using file locking.
- Validate script syntax before deployment.
- Maintain version-controlled source scripts.
- Independently review and test automation changes.

## 17. Validation Results

The implementation was validated by both project contributors.

- Healthy, warning and critical exit codes tested.
- Concurrent execution prevention tested.
- Expired report removal verified.
- Recent report preservation verified.
- Script deployment checksums matched.
- Consecutive automatic five-minute executions verified.
- Non-root execution and secure report permissions confirmed.

## 18. Disable Monitoring

To temporarily disable monitoring, execute:

```bash
crontab -e
```

Comment out or remove only the FinOps360 monitoring entry. Preserve unrelated scheduled jobs.

Confirm the change using:

```bash
crontab -l
```

## 19. Current Limitations

- Monitoring operates only while the VM is running.
- External alert notifications are not implemented.
- Reports are stored locally.
- Centralized dashboards are not implemented.
- The monitoring solution does not automatically remediate failures.
- Standard Cron does not replay all executions missed while the VM is stopped.

Future milestones will introduce Prometheus, Grafana and centralized alerting.
