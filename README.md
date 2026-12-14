# Linux Server Utilities

A collection of Bash automation scripts and configuration references for provisioning and managing core infrastructure services on **Ubuntu Server** (22.04+ / Debian-based systems).

## Overview

| Script / File | Service / Purpose | Execution Mode |
| --- | --- | --- |
| [`configure-netplan.sh`](./configure-netplan.sh) | Netplan network interface configurator (DHCP or static IP, routes, DNS) | Interactive |
| [`netplan_example_format.yaml`](./netplan_example_format.yaml) | Reference Netplan v2 YAML (Ethernet, Wi-Fi, Bonds, Bridges, VLANs, GRE/WireGuard) | Reference |
| [`setup-dns.sh`](./setup-dns.sh) | BIND9 (`named`) authoritative forward & reverse DNS server + `systemd-resolved` | Interactive |
| [`setup-dhcp-ntp.sh`](./setup-dhcp-ntp.sh) | `isc-dhcp-server` (DHCPv4) & `chrony` (NTP) server with automatic rollback | Interactive |
| [`apache-web-server-setup.sh`](./apache-web-server-setup.sh) | Apache2 web server + `vsftpd` FTP server with chroot jail | CLI flags |
| [`mysql-mariadb-setup.sh`](./mysql-mariadb-setup.sh) | MariaDB server setup and database/table/user management CLI | CLI flags |
| [`setup_ftp.sh`](./setup_ftp.sh) | `vsftpd` + OpenSSH `internal-sftp` chroot server | Positional args |
| [`setup_samba.sh`](./setup_samba.sh) | Samba (`smbd`) file sharing server | CLI flags |

## Prerequisites

- **OS:** Ubuntu Server (scripts use `apt`/`apt-get`, `systemctl`, `ufw`, `netplan`, and `systemd-resolved`).
- **Privileges:** Root access (`sudo`) is required for all setup scripts.
- **Dependencies:** `python3` (used by `setup-dhcp-ntp.sh`) and `python3-yaml` (auto-installed by `configure-netplan.sh` if missing).

## Getting Started

```bash
git clone https://github.com/wafi-here/linux-server-utilities
cd linux-server-utilities
chmod +x *.sh
```

---

## Script Reference

### 1. Network Configuration (`configure-netplan.sh`)

Interactively configures a target network interface in `/etc/netplan/*.yaml` (defaults to `/etc/netplan/01-netcfg.yaml` if none exist) using `python3-yaml` with a custom YAML dumper to preserve Netplan indentation.

- **Features:**
  - Auto-detects available network interfaces (excluding `lo`).
  - Supports DHCP (`dhcp4: true`) or static IPv4 (`addresses`, `routes` default gateway).
  - Configures `nameservers` (`addresses` and `search` domains), omitting empty fields cleanly.
  - Validates and applies changes with `netplan try --timeout 10` (automatically reverts if unconfirmed or invalid).
- **Usage:**
  ```bash
  sudo bash ./configure-netplan.sh
  ```
- **Reference:** See [`netplan_example_format.yaml`](./netplan_example_format.yaml) for full Netplan v2 syntax examples covering `ethernets`, `wifis`, `bonds`, `bridges`, `vlans`, and `tunnels` (GRE & WireGuard).

---

### 2. DNS Server (`setup-dns.sh`)

Interactively installs and configures **BIND9 (`named`)** with forward and reverse zones and integrates with `systemd-resolved`.

- **Prompts:**
  - **Domain Name** (default: `pas-paas.local`)
  - **Server IP** (default: `192.168.56.102`)
  - **Record Mode:**
    1. `standard`: Creates `server`, `host`, `client`, `www`, `ns1` (NS), and `admin` (MX) records.
    2. `custom`: Creates `server` and `www` plus custom space-separated hostnames.
- **What it does:**
  - Sets hostname via `hostnamectl` and updates `/etc/hosts`.
  - Installs `bind9`, `bind9-utils`, and `bind9-doc`.
  - Backs up existing `/etc/bind/named.conf.options` and `/etc/bind/named.conf.local` to `/root/bind9-backup-<timestamp>`.
  - Generates forward (`/etc/bind/forward.<domain>`) and reverse (`/etc/bind/reverse.<domain>`) zone files.
  - Opens UFW port `53` (TCP/UDP) if `ufw` is installed.
  - Routes domain queries on the default interface via `resolvectl`.
  - Validates config with `named-checkconf` and `named-checkzone`, enables `named`, and runs `dig` / `nslookup` checks.
- **Usage:**
  ```bash
  sudo bash ./setup-dns.sh
  ```

---

### 3. DHCP & NTP Server (`setup-dhcp-ntp.sh`)

Interactively installs and configures **`isc-dhcp-server`** and **`chrony`** on Ubuntu, with built-in error trapping and automatic rollback.

- **Prompts:**
  - Network interface (e.g., `enp0s3` / `enp0s8`)
  - Network subnet & netmask (e.g., `192.168.56.0` / `255.255.255.0`)
  - DHCP IP range start & end
  - Router / Gateway IP and DNS Server IP
  - Chrony `allow` network/CIDR (e.g., `192.168.56.0/24`)
- **What it does:**
  - Backs up `/etc/default/isc-dhcp-server`, `/etc/dhcp/dhcpd.conf`, and `/etc/chrony/chrony.conf` to `/var/backups/dhcp_ntp_setup_<timestamp>/` and restores them automatically on failure (`trap rollback ERR`).
  - Updates `INTERFACESv4` and manages the subnet block in `dhcpd.conf` between `# === BEGIN MANAGED DHCP BLOCK ===` and `# === END MANAGED DHCP BLOCK ===` markers to avoid duplicates.
  - Configures `allow <CIDR>` in `chrony.conf`, then enables and restarts both services.
- **Usage:**
  ```bash
  sudo bash ./setup-dhcp-ntp.sh
  ```

---

### 4. Apache Web Server & FTP (`apache-web-server-setup.sh`)

Installs **Apache2** and **vsftpd**, configures UFW, and sets up a chrooted FTP user directory.

- **Options:**
  - `-U, --user <username>` *(required)*: FTP/system username.
  - `-w, --webroot <path>` *(optional, default: `/var/www/html`)*: Web root path.
  - `-u, --upgrade` *(optional)*: Run `apt upgrade -y` during setup.
  - `-h, --help`: Show usage help.
- **What it does:**
  - Installs `apache2`, allows `'Apache'` in UFW, and enables UFW (`ufw --force enable`).
  - Installs and enables `vsftpd`, backs up `/etc/vsftpd.conf` to `/etc/vsftpd.conf.orig`, and enables `write_enable`, `local_umask=022`, `chroot_local_user`, `allow_writeable_chroot`, `local_root=/home/$USER/ftp`, and passive ports `4000-5000`.
  - Creates the system user (prompting for a password) and configures `/home/<user>/ftp` (read-only root) and `/home/<user>/ftp/upload` (writable).
- **Usage:**
  ```bash
  sudo bash ./apache-web-server-setup.sh -U yolanda
  sudo bash ./apache-web-server-setup.sh -U yolanda -w /var/www/html -u
  ```

---

### 5. MariaDB Server & Management CLI (`mysql-mariadb-setup.sh`)

Installs **MariaDB** for remote access and provides helper flags for quick database, table, data, and user operations.

- **Setup:**
  ```bash
  sudo bash ./mysql-mariadb-setup.sh --setup-db
  ```
  - Installs `mariadb-server`, creates database `db_perusahaan` and remote user `admin_db`@`%` (default password: `rahasia123` — change this in production).
  - Sets `bind-address = 0.0.0.0` in `/etc/mysql/mariadb.conf.d/50-server.cnf`.
  - Opens UFW for `OpenSSH` and `3306/tcp`, enables UFW, and restarts `mariadb`.
- **Database & User Operations:**
  ```bash
  sudo bash ./mysql-mariadb-setup.sh --create-db my_db
  sudo bash ./mysql-mariadb-setup.sh --drop-db my_db
  sudo bash ./mysql-mariadb-setup.sh --create-table my_db users "id INT, nama VARCHAR(50)"
  sudo bash ./mysql-mariadb-setup.sh --insert-data my_db users "1, 'Budi'"
  sudo bash ./mysql-mariadb-setup.sh --delete-data my_db users "id=1"
  sudo bash ./mysql-mariadb-setup.sh --create-user devuser strongpass
  sudo bash ./mysql-mariadb-setup.sh --change-password devuser newpass
  ```

---

### 6. FTP & SFTP Server (`setup_ftp.sh`)

Installs **`vsftpd`** and **`openssh-server`**, configuring an SFTP chroot environment (`internal-sftp`) for users in the `ftpaccess` group.

- **Arguments (all 3 required):**
  1. `FTP_USER`: FTP/SFTP username to create or update (shell set to `/usr/sbin/nologin`).
  2. `FTP_SUBDIR`: Working subdirectory inside `/home/<FTP_USER>/`.
  3. `OWNER_USER`: Primary owner of `/home/<FTP_USER>` and the subdirectory.
- **What it does:**
  - Backs up `/etc/vsftpd.conf` and `/etc/ssh/sshd_config` (`.bak`).
  - Disables anonymous FTP, enables local/write FTP access, and appends a `Match group ftpaccess` SFTP chroot block to `sshd_config`.
  - Creates the `ftpaccess` group, creates/updates `FTP_USER`, prompts for a password, and configures directory ownership/permissions.
- **Usage:**
  ```bash
  sudo bash ./setup_ftp.sh iaas www yolanda
  ```

---

### 7. Samba File Server (`setup_samba.sh`)

Installs **Samba (`smbd`)**, creates a shared directory under `/home/<share>`, configures user/group access, and opens UFW ports `139/tcp` and `445/tcp`.

- **Options (all 3 required):**
  - `-u, --user <username>`: Samba & Linux username.
  - `-g, --group <group>`: System group name.
  - `-s, --share <share>`: Share name and directory (`/home/<share>`).
  - `-h, --help`: Show usage help.
- **Usage:**
  ```bash
  sudo bash ./setup_samba.sh -u yolan -g yolan -s datakantor
  ```
- **Client Access:**
  - **Windows:** `\\<IP_SERVER>\<share>`
  - **Linux:**
    ```bash
    sudo mkdir -p /mnt/share
    sudo mount -t cifs -o username=<user> //<IP_SERVER>/<share> /mnt/share
    ```

---

## Notes

- **Firewall Side Effects:** `apache-web-server-setup.sh` and `mysql-mariadb-setup.sh --setup-db` run `ufw --force enable`. Ensure SSH (`OpenSSH`) is allowed before running `apache-web-server-setup.sh` on a remote server so you do not lock yourself out.
- **Backups:** Most scripts back up modified system configs (`/etc/bind`, `/etc/vsftpd.conf`, `/etc/ssh/sshd_config`, `/etc/dhcp/dhcpd.conf`, `/etc/chrony/chrony.conf`) before writing changes.
