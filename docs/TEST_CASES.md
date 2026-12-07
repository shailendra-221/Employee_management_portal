# System test results (fill in during the live demonstration)

| No | Test | Action | Expected | Actual | Pass/Fail | Screenshot |
|----|------|--------|----------|--------|-----------|------------|
| T1 | Fresh deployment | `sudo puppet agent -t` on clean app-server | Portal opens, services run | | | |
| T2 | Idempotency | Run the agent again | No changes reported | | | |
| T3 | Drift correction | `failure_tests.sh drift`, then Puppet run | Config restored, Apache running | | | |
| T4 | Apache failure | `failure_tests.sh apache` | HTTP/HTTPS CRITICAL, email, recovery after Puppet run | | | |
| T5 | MySQL failure | `failure_tests.sh mysql` | MySQL process CRITICAL, /health/ = 503 | | | |
| T6 | Disk pressure | `failure_tests.sh disk` | Disk WARNING then CRITICAL | | | |
| T7 | High CPU | `failure_tests.sh cpu` | Load WARNING/CRITICAL | | | |
| T8 | Network block | Remove port 80/443 rule in security group, restore | Health checks fail then recover | | | |
| T9 | Application functions | Sign in, add department, employee, attendance | All work, data in MySQL | | | |
| T10 | Wrong password | Bad login | Access denied | | | |
| T11 | Rebuild | Terminate app-server, launch new, join Puppet | Same environment returns | | | |
