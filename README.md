# budka

Homelab infrastructure for a Proxmox node, driven entirely by Ansible. It
provisions an Ubuntu VM on Proxmox, bootstraps it, and deploys a Docker-based
*arr media stack backed by NAS storage over NFS. Jellyfin runs separately in its
own LXC.

## Layout

```
budka/
└── ansible/
    ├── inventory/hosts.yml   # Proxmox node + the arr VM
    ├── group_vars/all/       # provisioning + stack config; secrets.yml (gitignored)
    ├── playbooks/
    │   ├── provision.yml     # create the VM on Proxmox (clone template)
    │   ├── prep-template.yml # optional: build a cloud-init template
    │   ├── site.yml          # configure the VM: common -> docker -> arr
    │   ├── ping.yml
    │   └── restart.yml
    ├── roles/
    │   ├── common/           # base packages + SSH/sudo hardening
    │   ├── docker/           # Docker Engine + Compose plugin
    │   └── arr/              # NFS mount + arr compose stack
    └── examples/             # stashed k3s inventory (not used)
```

## Prerequisites

```bash
cd ansible
ansible-galaxy collection install -r requirements.yml
pip install 'proxmoxer>=2.3' requests
cp group_vars/all/secrets.yml.example group_vars/all/secrets.yml   # add API token
```

Edit `group_vars/all/vars.yml` (Proxmox host/token id, node, template, VM IP,
SSH key) and `inventory/hosts.yml` (node IP, VM IP). The `ubuntu-cloud` template
must have a cloud-init drive (`ide2`); if it doesn't, run
`ansible-playbook playbooks/prep-template.yml` once.

## 1. Provision the VM

```bash
ansible-playbook playbooks/provision.yml
```

Clones the template, applies CPU/RAM + cloud-init (user, SSH key, static IP),
resizes the disk, starts the VM, and waits for SSH.

## 2. Configure the host + deploy the stack

```bash
ansible-playbook playbooks/site.yml
```

Installs Docker, mounts the NAS share at `/mnt/media`, and brings up the stack
in `/opt/arr`.

## 3. The stack

| Service       | Port | Purpose                                    |
|---------------|------|--------------------------------------------|
| qBittorrent   | 8080 | Download client                            |
| Prowlarr      | 9696 | Indexer manager (add Nyaa + AnimeTosho)    |
| Radarr        | 7878 | Movies                                     |
| Sonarr        | 8989 | TV shows + anime (one instance)            |
| Recyclarr     | —    | Auto-applies TRaSH quality/anime profiles  |
| Jellyseerr    | 5055 | Requests, wired to the Jellyfin LXC        |

Media lives under one NFS mount (`/mnt/media` -> `/data` in containers) so the
*arrs hardlink from `downloads/` into the library instead of copying.

### Anime setup

A single Sonarr handles both standard TV and anime (Sonarr v4 manages anime via
per-series settings, so a second instance isn't needed).

1. In Prowlarr, add **Nyaa** and **AnimeTosho**, sync indexers to Sonarr.
2. Boot each service once, copy its API key (Settings → General).
3. Put the keys in `/opt/arr/config/recyclarr/recyclarr.yml`, then:
   ```bash
   cd /opt/arr && docker compose run --rm recyclarr sync
   ```
   Recyclarr creates both a standard TV profile and an `[Anime]` profile.
4. For each anime show in Sonarr: set **Series Type = Anime** and assign the
   `[Anime]` quality profile.

For top-tier anime metadata in Jellyfin, uncomment the **Shoko** service in the
compose template and add the **Shokofin** plugin to Jellyfin.
