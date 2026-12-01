# Profile site deployment

This repository owns the profile site's static files, deployment workflow,
container, updater, and Caddy route for `https://hooman.jlpr.ir/`. The site runs
as a separate Docker Compose project on the VPS; it does not run Charsu's
Compose release or rebuild Charsu images.

## VPS layout

- `/opt/hooman-profile` contains this project's Compose file, updater, and
  versioned static releases.
- The `hooman-profile` Compose project runs the `hooman_profile_site` container
  on the existing private `dev_vipshot_web_edge` Docker network. It publishes
  no host ports.
- `deployment/hooman.caddy` owns the profile hostname route. The shared Caddy
  edge imports optional site snippets from `/opt/vipshot-caddy-extra`; Charsu
  keeps only that generic import and does not define the profile hostname or
  service.
- Profile updates take `/run/lock/vipshot-vps-deploy.lock`, the same host lock
  used by Charsu VPS releases. Both release paths wait up to five minutes for
  the other to finish. A second lock serializes profile-only updates.

The updater fetches the exact commit SHA from this public repository, copies
only the static runtime files, and atomically switches `current`. It validates
and starts the independent profile container, then validates and reloads the
shared Caddy edge. Previous content releases remain available for rollback.

## GitHub Actions

`.github/workflows/deploy-profile-site.yml` deploys each push to `master`. A
manual run from `master` can deploy its selected revision or roll back to a
previous full commit SHA. Runs share the `profile-site-production` concurrency
group and do not cancel an active deployment.

The runner sends only a validated 40-character commit SHA over SSH. The key is
restricted to one forced command that invokes the root-owned profile updater.
It cannot run a shell or the Charsu deployment script.

Configure these repository-level Actions variables in
`HoomanJCode/hoomanjcode.github.io`:

| Name | Value |
| --- | --- |
| `PROFILE_VPS_HOST` | VPS hostname or IP address |
| `PROFILE_VPS_USER` | `profile-deploy` |
| `PROFILE_VPS_KNOWN_HOSTS` | Verified `host ssh-ed25519 public-key` line |

Configure this repository-level Actions secret:

| Name | Value |
| --- | --- |
| `PROFILE_VPS_SSH_KEY` | Private Ed25519 key for the restricted `profile-deploy` account |

Use the VPS Ed25519 host key already verified for this server when setting
`PROFILE_VPS_KNOWN_HOSTS`; do not trust a fresh `ssh-keyscan` result without
comparing its fingerprint to the accepted host key. The runner uses strict
host-key checking and ignores the runner image's global `known_hosts` file.

## Provisioning the VPS account

Create a dedicated Ed25519 key pair for this repository. Keep its private key
out of the repository and store it only as `PROFILE_VPS_SSH_KEY`. Copy the
setup script, updater, Compose file, Caddy route, and public key to a temporary
directory on the VPS, then run the setup script as root:

```bash
bash /tmp/profile-deploy-setup/setup-profile-deploy-access.sh \
  /tmp/profile-deploy-setup/profile-deploy.pub
```

The setup creates or secures the `profile-deploy` account, disables SSH
password and keyboard-interactive authentication for it, installs the forced
key, and grants passwordless sudo only for a root-owned SHA-validating wrapper.
Unexpected existing `authorized_keys` entries cause setup to stop for review.

After setup, configure the GitHub variables and secret above, then push the
workflow to `master`. Do not put the private key in Actions variables, commit
it, or use the root VPS account in GitHub Actions.

## Rollback

Open **Actions → Deploy profile site → Run workflow** from `master` and enter
the full 40-character SHA of the profile revision to restore. The updater
atomically activates the selected static release and keeps prior releases on
the VPS.
