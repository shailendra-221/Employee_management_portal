# Automated Employee Management Portal (Puppet + Nagios)

Django portal (employees, departments, attendance, `/health/`) whose servers are built by **Puppet 8**
and monitored by **Nagios Core 4 + NRPE**. Course: INT333, Lovely Professional University.

```
app/        Django project (portal, employees, templates, static, tests)
puppet/     Puppet environment (site.pp, Hiera data, role + profile modules)
scripts/    run_local.sh, setup_puppet_server.sh, setup_puppet_agent.sh, deploy_puppet_code.sh, failure_tests.sh
docs/       TEST_CASES.md
```

## A. Run the portal on your laptop (2 minutes, no Puppet needed)

```bash
cd employee-portal-devops
./scripts/run_local.sh          # needs Python 3.10+
```
Open http://127.0.0.1:8000 and sign in with `admin` / `Admin12345`.
Run tests: `cd app && .venv/bin/python manage.py test`  (10 tests).

## B. Full deployment: Puppet + Nagios on two Ubuntu 22.04 servers

### 1. Prepare
1. Push this repo to **your own public GitHub repo** (the app server clones it).
2. Create two Ubuntu 22.04 servers (AWS EC2 or VirtualBox) in the same private network:
   - `mgmt-server` (Puppet Server + Nagios): 2 GB RAM, e.g. t3.small
   - `app-server`: 1-2 GB RAM, e.g. t3.micro/small
3. Security groups / firewall (UFW also enforces these):

   | Port | Server | Allowed from |
   |------|--------|--------------|
   | 22 | both | your IP |
   | 80, 443 | app-server | public |
   | 80 | mgmt-server | your IP (Nagios UI) |
   | 8140 | mgmt-server | app-server |
   | 5666 | app-server | mgmt-server |

4. Edit `puppet/environments/production/data/common.yaml`: set `network::nagios_ip`, `network::app_ip`,
   `network::admin_ip`, `profile::app::app_repo` (your GitHub URL), `profile::app::allowed_hosts`
   (must include the app private IP and public IP/DNS), and `profile::nagios_server::admin_email`.
   Commit and push.

> **SSH warning:** Puppet disables SSH password login. Make sure you log in with a key
> (EC2 does this by default). On VirtualBox, set `profile::base::disable_ssh_password: false`.

### 2. mgmt-server
```bash
git clone https://github.com/YOU/employee-portal-devops.git && cd employee-portal-devops
sudo ./scripts/setup_puppet_server.sh
sudo cp puppet/environments/production/data/secrets.yaml.example \
        /etc/puppetlabs/code/environments/production/data/secrets.yaml
sudo nano /etc/puppetlabs/code/environments/production/data/secrets.yaml   # set real passwords
sudo /opt/puppetlabs/bin/puppet agent -t     # installs Nagios (run twice if the first run reports errors)
```
Nagios UI: `http://<mgmt-public-ip>/nagios4` (user `nagiosadmin`, password from secrets.yaml).

### 3. app-server
```bash
git clone https://github.com/YOU/employee-portal-devops.git && cd employee-portal-devops
sudo MGMT_IP=<mgmt private ip> ./scripts/setup_puppet_agent.sh
```
Then on **mgmt-server** sign the certificate:
```bash
sudo /opt/puppetlabs/bin/puppetserver ca list
sudo /opt/puppetlabs/bin/puppetserver ca sign --certname app-server
```
Back on **app-server** (this single run builds everything):
```bash
sudo /opt/puppetlabs/bin/puppet agent -t
```
Open `https://<app-public-ip>/` (accept the self-signed warning) and sign in as `admin` with the
`profile::app::admin_password` from secrets.yaml. Health check: `/health/` returns `ok`.

### 4. Verify
- Run the agent again: it should report **no changes** (T2).
- Nagios -> Services: all 10 checks for `app-server` turn green after a few minutes.
- Alerts by email: set `smtp_host`, `smtp_user` and `smtp_password` (e.g. Gmail app password, port 587).

### 5. Updating
Push to GitHub. Puppet pulls the new code on its next run (every 5 minutes).
Change Puppet code or Hiera: re-run `sudo ./scripts/deploy_puppet_code.sh` on mgmt-server.

### 6. Failure tests (on app-server)
`sudo ./scripts/failure_tests.sh apache|mysql|disk|cpu|drift|fix` and record results in `docs/TEST_CASES.md`.

## Troubleshooting
- **Nagios health check gets HTTP 400**: add the app private IP to `profile::app::allowed_hosts`.
- **Agent cannot reach master**: open port 8140 from app-server; check `/etc/hosts` has `puppet`.
- **Puppet Server out of memory**: use a 2 GB instance.
- **Package/path differences on Nagios 4**: fix the manifest and re-run the agent (runs are idempotent).
- **Passwords in secrets.yaml**: use letters and digits only (they are placed in shell commands and an env file).
