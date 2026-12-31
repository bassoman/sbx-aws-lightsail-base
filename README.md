# sbx-aws-lightsail-base
Base Docker microVM environment for AWS Lightsail testing/dev

## Install Script (`.install`)

`.install` is a standalone bash script equivalent of the `Dockerfile`. Run it directly on an Ubuntu 24.04 host to provision the same environment without Docker.

### Usage

```bash
sudo bash .install
```

### What it does

1. **Base utilities** — installs `curl`, `git`, `unzip`, `ca-certificates`, `sudo`, `less`, and `jq` via `apt-get`.
2. **AWS CLI v2** — detects the host architecture (`x86_64` or `aarch64`) and installs the matching AWS CLI v2 binary from the official Amazon endpoint, then cleans up the installer.
3. **AWS pager** — sets `AWS_PAGER=""` to disable automatic paging of AWS CLI output through `less`.
4. **Workspace scripts** — copies `scripts/*.sh` to `/workspace/scripts/` and marks them executable.

The script uses `set -euo pipefail`, so it aborts immediately on any error.
