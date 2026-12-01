# Profile site deployment

This repository owns the profile site's static files, dedicated Docker
container, release updater, and deployment workflow for
`https://hooman.jlpr.ir/`. The public Caddy edge remains owned by the VPS's
platform stack. The profile deployment never checks out, changes, or releases
the Charsu repository.

## VPS layout and publishing contract

- `/opt/hooman-profile` contains this project's Compose file, approved site
  manifest, updater, and versioned static releases.
- The `hooman-profile` Compose project runs the `hooman_profile_site` container
  and publishes no host ports. Its Compose network is private to the project.
- The host-level `site-hosting` service owns the approved hostname registry
  and attaches the running profile container and Caddy to a private network
  dedicated to this site. The profile repository does not need to know the edge
  container or network name.
- Profile updates use `/opt/hooman-profile/.deploy.lock`. Route updates use
  the host manager's own lock and Caddy API ETag checks; the profile updater
  does not reload or edit Caddy configuration.

The updater fetches the exact commit SHA from this public repository, copies
only the static runtime files, and atomically switches `current`. It validates
and starts the independent profile container, checks its health, then asks the
host manager to reconcile registered routes and network attachment. Previous
content releases remain available for rollback.

## One-time host setup

Install and review the VPS host-level publishing package first. Configure
`allowed_host_suffixes` to include only the DNS zone reserved for independent
sites; keep Charsu's dynamically authorized custom-domain pool outside that
zone. Confirm DNS for `hooman.jlpr.ir` points to the VPS.

As root, run `deployment/setup-profile-deploy-access.sh` with the public key for
the restricted GitHub Actions account. The script installs the profile updater,
Compose file, and manifest under `/opt/hooman-profile`; it does not install or
edit Caddy configuration. Then, as root, approve the profile hostname once:

```bash
/usr/local/sbin/site-hosting route-add /opt/hooman-profile/site-manifest.json
```

The host manager refuses hostnames outside the approved DNS zones or ones
already routed to another service. Once the route is registered, each profile
deployment starts the site's own container and runs
`/usr/local/sbin/site-hosting reconcile` through the root-owned updater. The
host manager restores the registered route after a Caddy restart.

## GitHub Actions

`.github/workflows/deploy-profile-site.yml` deploys each push to `master`. A
manual run from `master` can deploy its selected revision or roll back to a
previous full commit SHA. Runs share the `profile-site-production` concurrency
group and do not cancel an active deployment.

The runner sends only a validated 40-character commit SHA over SSH. The key is
restricted to one forced command that invokes the root-owned profile updater.
It cannot run a shell or invoke other host deployment commands.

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
setup script, updater, Compose file, manifest, and public key to a temporary
directory on the VPS, then run the setup script as root:

```bash
bash /tmp/profile-deploy-setup/setup-profile-deploy-access.sh \
  /tmp/profile-deploy-setup/profile-deploy.pub
```

The setup creates or secures the `profile-deploy` account, disables SSH
password and keyboard-interactive authentication for it, installs the forced
key, and grants passwordless sudo only for a root-owned SHA-validating wrapper.
Unexpected existing `authorized_keys` entries cause setup to stop for review.

After the one-time host route registration, configure the GitHub variables and
secret above. The existing workflow remains push-triggered on `master`; its
GitHub enablement is unchanged by these local changes. Do not put the private
key in Actions variables, commit it, or use the root VPS account in GitHub
Actions.

## Rollback

Open **Actions → Deploy profile site → Run workflow** from `master` and enter
the full 40-character SHA of the profile revision to restore. The updater
atomically activates the selected static release and keeps prior releases on
the VPS.
