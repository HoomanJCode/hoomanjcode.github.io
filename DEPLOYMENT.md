# Profile site deployment

The site is published from this repository to the dedicated static-site
container behind `https://hooman.jlpr.ir/`. It shares the VPS with Charsu, but
it does not run the Charsu Compose deployment or rebuild Charsu images.

## Workflow

`.github/workflows/deploy-profile-site.yml` deploys each push to `master`. A
manual run from `master` can deploy the selected revision or roll back to a
previous full commit SHA. Runs share the `profile-site-production` concurrency
group and do not cancel an active deployment.

The runner sends only the validated 40-character commit SHA over SSH. The VPS
SSH key is restricted to one forced command, which invokes
`/opt/CafeVipClub_test/Deploy/vps/update-profile-site.sh`. The updater fetches
that exact public GitHub revision, copies only the runtime site files, then
atomically switches the profile container's `current` symlink.

The updater takes `/run/lock/vipshot-vps-deploy.lock`, the same lock used by
Charsu's full VPS release. It waits up to five minutes for the other release to
finish, so the two deployments cannot modify the VPS at the same time. A second
profile-specific lock also prevents two profile refreshes from overlapping.

## GitHub configuration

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
comparing its fingerprint to the previously accepted host key. The runner
uses strict host-key checking and ignores the runner image's global
`known_hosts` file.

## Provisioning the restricted account

Create a dedicated Ed25519 key pair for this repository. Keep the private key
out of the repository and use it only as `PROFILE_VPS_SSH_KEY`. From an
existing authorized root session, copy the public key to the VPS and run:

```bash
sudo bash deployment/setup-profile-deploy-access.sh /tmp/profile-deploy.pub
```

The setup script creates the `profile-deploy` account with an undisclosed,
random password, then disables password and keyboard-interactive SSH for that
account. It installs one forced SSH key with forwarding and PTY disabled and
grants passwordless sudo for a root-owned SHA-validating wrapper only. The
wrapper calls the profile updater; it cannot run a shell or the Charsu
deployment script. Existing unexpected `authorized_keys` entries cause setup
to stop for review rather than being overwritten.

After setup, add the repository variables and secret above, then push the
workflow to `master`. Do not put the private key in Actions variables, commit
it, or use the root VPS account in GitHub Actions.

## Rollback

Open **Actions → Deploy profile site → Run workflow** from `master` and enter
the full 40-character SHA of the profile revision to restore. The VPS retains
prior release directories under `hooman-profile/releases/`; the workflow
atomically switches the active revision after the selected archive passes the
updater's checks.
