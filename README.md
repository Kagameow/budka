# budka

Ansible-managed homelab platform for a Proxmox node. It provisions Ubuntu VMs
from a cloud-init template, bootstraps them (base packages, hardening, Docker),
and deploys Docker Compose stacks. The first stack is an *arr media stack backed
by NAS storage over NFS; Jellyfin runs separately in its own LXC.

## Layout

```
budka/
├── Makefile                     # common operations (make help)
└── ansible/
    ├── inventory/
    │   ├── hosts.yml             # Proxmox node + stack hosts (grouped)
    │   └── group_vars/
    │       ├── all/              # global config; secrets.yml (gitignored)
    │       └── arr.yml           # arr stack config (scoped to the arr group)
    ├── playbooks/
    │   ├── provision.yml         # create VMs on Proxmox (loops the vms list)
    │   ├── prep-template.yml     # build the verified Ubuntu cloud template
    │   ├── site.yml              # configure hosts + deploy stacks
    │   ├── ping.yml / restart.yml
    └── roles/
        ├── common/               # base packages + SSH/sudo hardening
        ├── docker/               # Docker Engine + Compose plugin
        ├── nfs_mount/            # generic: mount NFS shares + create subdirs
        ├── docker_compose/       # generic: config dirs + compose lifecycle
        └── stacks/
            └── arr/              # arr-specific compose + config
```

## Prerequisites

```bash
brew install mise                          # one-time per Mac
mise install                               # pinned Python + uv
mise run bootstrap                         # locked Python deps + collections
cp ansible/inventory/group_vars/all/secrets.yml.example \
   ansible/inventory/group_vars/all/secrets.yml # add the Proxmox API token
```

Budka keeps its controller environment project-local: mise pins Python and uv,
uv owns `.venv` and `uv.lock`, and Galaxy collections install under
`ansible/collections`. Do not install Ansible globally with Homebrew or pip.

Run `make prep-template` once to build the verified Ubuntu 26.04 LTS template.
The image build and SHA-256 are pinned in `group_vars/all/vars.yml`; the task is
idempotent and refuses to overwrite an unrelated or differently-versioned VMID.

## Usage

```bash
mise run check       # imports, inventory, and playbook syntax
mise run provision   # create VMs defined in inventory/group_vars/all/vars.yml
mise run deploy      # configure hosts and bring up their stacks
mise run dry-run     # preview deploy changes
```

Equivalent `make` aliases remain available (`make deps`, `make provision`,
`make deploy`, `make check`).

`provision.yml` clones the template, applies CPU/RAM + cloud-init (user, SSH key,
static IP), resizes the disk, and starts each VM. `site.yml` applies the base
roles (`common`, `docker`) to every stack host, then each host's stack role.

## Adding a new stack

1. **Compose template** — create `roles/stacks/<name>/templates/docker-compose.yml.j2`
   (and `env.j2` if needed) plus a thin `roles/stacks/<name>/tasks/main.yml` that
   renders the templates and includes the `docker_compose` role (see `arr` for a
   reference). Use `nfs_mount` if the stack needs NAS storage.
2. **Variables** — add `inventory/group_vars/<name>.yml` with the stack's settings.
3. **VM + inventory** — reserve a unique VMID, add an entry to `vms` in
   `inventory/group_vars/all/vars.yml` and a
   host under a new `<name>` child group in `inventory/hosts.yml`.
4. **Wire it up** — add a play in `site.yml` mapping `hosts: <name>` to the stack
   role, then `make provision && make deploy`.

## The arr stack

| Service     | Port | Purpose                                    |
|-------------|------|--------------------------------------------|
| qBittorrent | 8080 | Download client                            |
| Prowlarr    | 9696 | Indexer manager (add Nyaa + AnimeTosho)    |
| Radarr      | 7878 | Movies                                     |
| Sonarr      | 8989 | TV shows + anime (single instance)         |
| Jellyseerr  | 5055 | Requests, wired to the Jellyfin LXC        |
| Shoko       | 8111 | Anime metadata (pairs with Shokofin)       |
| Recyclarr   | —    | Auto-applies TRaSH quality/anime profiles  |

Media lives under one NFS mount (`/mnt/media` -> `/data` in containers) so the
*arrs hardlink from `downloads/` into the library instead of copying.

### Anime setup

A single Sonarr handles both standard TV and anime (Sonarr v4 manages anime via
per-series settings).

1. In Prowlarr, add **Nyaa** and **AnimeTosho**, sync indexers to Sonarr.
2. Boot each service once so its API key is generated. Ansible reads the key
   from Sonarr's local config when rendering Recyclarr's managed config.
3. Sync the maintained anime profiles and custom formats:
   ```bash
   cd /opt/arr && docker compose run --rm recyclarr sync sonarr
   ```
4. For each anime show in Sonarr, set **Series Type = Anime**. Use
   `Anime 1080p Encodes` by default and assign `Anime 4K Preferred Encodes`
   only to selected series. Both profiles reject remuxes; the 4K profile
   permits encoded 2160p releases with 1080p fallback.

For anime metadata in Jellyfin, add the **Shokofin** plugin to Jellyfin and point
it at the Shoko service.
