# budka

Homelab infrastructure for a Proxmox node. Terraform provisions an Ubuntu VM;
Ansible bootstraps it and deploys a Docker-based *arr media stack backed by NAS
storage over NFS. Jellyfin runs separately in its own LXC.

## Layout

```
budka/
├── terraform/            # Proxmox VM (providers / variables / main / outputs)
└── ansible/
    ├── inventory/        # host inventory
    ├── group_vars/all/   # stack config: NFS paths, ports, PUID/PGID, jellyfin URL
    ├── playbooks/        # site.yml (provision), ping.yml, restart.yml
    ├── roles/
    │   ├── common/       # base packages + SSH/sudo hardening
    │   ├── docker/       # Docker Engine + Compose plugin
    │   └── arr/          # NFS mount + arr compose stack
    └── examples/         # stashed k3s inventory (not used)
```

## 1. Provision the VM (Terraform)

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # then edit: token, node, IP, SSH key
terraform init
terraform apply
```

`terraform.tfvars` is gitignored — real secrets never get committed.

## 2. Configure the host + deploy the stack (Ansible)

```bash
cd ansible
ansible-galaxy collection install -r requirements.yml   # once

# edit inventory/hosts.yml       -> VM IP + SSH key
# edit group_vars/all/vars.yml   -> NFS server/export, PUID/PGID, jellyfin URL, ports

ansible-playbook playbooks/site.yml
```

This installs Docker, mounts the NAS share at `/mnt/media`, and brings up the
stack in `/opt/arr`.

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
