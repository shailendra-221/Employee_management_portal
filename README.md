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

## B. Full deployment: AWS + Puppet + Nagios

The Terraform configuration creates a dedicated VPC and two Ubuntu 22.04 EC2
instances: a Puppet Server/Nagios management host and the employee portal host.
Terraform configures the network rules, allowing SSH and the Nagios UI only from
your administrator CIDR, the portal on HTTP/HTTPS, and Puppet/NRPE traffic only
between the two instances.

### 1. Provision AWS

Install Terraform and the AWS CLI, configure your AWS CLI profile/SSO login, and
create an EC2 key pair in the region you will use. Do not put AWS credentials in
Terraform files or commit them to Git.

From PowerShell at the repository root:

```powershell
Copy-Item terraform\terraform.tfvars.example terraform\terraform.tfvars
```

Edit `terraform/terraform.tfvars`: set your region, the EC2 key pair name, and
your public IP as `admin_cidr` (for example `198.51.100.25/32`). If you use a
named AWS CLI profile, select it in the same PowerShell session before running
Terraform:

```powershell
$env:AWS_PROFILE = "your-profile-name"
Set-Location terraform
terraform init
terraform validate
terraform plan
terraform apply
terraform output
```

Save the output values. Before deploying Puppet, edit
`puppet/environments/production/data/common.yaml`:

- Set `network::nagios_ip` and `network::app_ip` to the Terraform **private** IP
  outputs.
- Set `network::admin_ip` to your public IP without `/32` (or `any` only if you
  intentionally want the host firewall to allow SSH from anywhere; AWS still
  restricts SSH to `admin_cidr`).
- Set `profile::app::allowed_hosts` to include `app-server`, the app private IP,
  and the app public IP (or public DNS).
- Confirm `profile::app::app_repo` points to a Git repository the EC2 instances
  can clone.
- Set `profile::nagios_server::admin_email` for Nagios alerts.

Commit/push those Hiera values before cloning this repository on the EC2 hosts.
The project’s public repository URL is used by the app Puppet profile.

### 2. Install Puppet Server and Nagios

From PowerShell, SSH to `management_public_ip` using your EC2 private key:

```powershell
ssh -i "C:\path\to\your-key.pem" ubuntu@<management_public_ip>
```

Then run these commands on the management host:

```bash
git clone https://github.com/shailendra-221/Employee_management_portal.git
cd Employee_management_portal
sudo ./scripts/setup_puppet_server.sh
sudo cp puppet/environments/production/data/secrets.yaml.example \
        /etc/puppetlabs/code/environments/production/data/secrets.yaml
sudo nano /etc/puppetlabs/code/environments/production/data/secrets.yaml   # set real passwords
sudo /opt/puppetlabs/bin/puppet agent -t     # installs Nagios (run twice if the first run reports errors)
```
Nagios UI: `http://<management_public_ip>/nagios4` (user `nagiosadmin`, password from secrets.yaml).

### 3. Install Puppet agent and portal

From PowerShell, SSH to `app_public_ip` with the same EC2 key:

```powershell
ssh -i "C:\path\to\your-key.pem" ubuntu@<app_public_ip>
```

Then run these commands on the app host:

```bash
git clone https://github.com/shailendra-221/Employee_management_portal.git
cd Employee_management_portal
sudo MGMT_IP=<mgmt private ip> ./scripts/setup_puppet_agent.sh
```

On **mgmt-server**, sign the app server's certificate:

```bash
sudo /opt/puppetlabs/bin/puppetserver ca list
sudo /opt/puppetlabs/bin/puppetserver ca sign --certname app-server
```

Back on **app-server**, run Puppet to build and start the portal:

```bash
sudo /opt/puppetlabs/bin/puppet agent -t
```
Open `https://<app_public_ip>/` (accept the self-signed certificate warning) and
sign in as `admin` with the `profile::app::admin_password` from secrets.yaml.
Health check: `/health/` returns `ok`.

### 4. Verify and update

- Run the agent again: it should report **no changes** (T2).
- Nagios -> Services: all 10 checks for `app-server` turn green after a few minutes.
- Alerts by email: set `smtp_host`, `smtp_user` and `smtp_password` (e.g. Gmail app password, port 587).
Push to GitHub. Puppet pulls the new code on its next run (every 5 minutes).
Change Puppet code or Hiera: re-run `sudo ./scripts/deploy_puppet_code.sh` on mgmt-server.

### 5. Failure tests and cleanup

`sudo ./scripts/failure_tests.sh apache|mysql|disk|cpu|drift|fix` and record results in `docs/TEST_CASES.md`.
When finished, destroy the AWS resources from the Terraform directory with
`terraform destroy` to avoid ongoing EC2/storage/network charges. Keep your
Terraform state file private; it is ignored by Git.

### Existing/manual deployment

You can still follow the same Puppet/Nagios steps on Ubuntu 22.04 VMs. For VMs,
create the two hosts in the same private network and configure the required ports:
22 from your IP, 80/443 to the app host, 80 to the management host from your IP,
8140 from app to management, and 5666 from management to app. Set the private
addresses in `common.yaml` before running Puppet.

## Troubleshooting
- **Nagios health check gets HTTP 400**: add the app private IP to `profile::app::allowed_hosts`.
- **Agent cannot reach master**: open port 8140 from app-server; check `/etc/hosts` has `puppet`.
- **Puppet Server out of memory**: use a 2 GB instance.
- **Package/path differences on Nagios 4**: fix the manifest and re-run the agent (runs are idempotent).
- **Passwords in secrets.yaml**: use letters and digits only (they are placed in shell commands and an env file).
