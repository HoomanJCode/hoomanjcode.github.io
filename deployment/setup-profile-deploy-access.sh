#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

fail() {
  printf 'Profile deployment access setup refused: %s\n' "$*" >&2
  exit 1
}

[[ "$EUID" == 0 ]] || fail 'run this one-time setup as root'
[[ "$#" == 1 && -f "$1" && -r "$1" ]] || fail 'pass a readable file containing the deployment public key'
site_hosting='/usr/local/sbin/site-hosting'
[[ -x "$site_hosting" && ! -L "$site_hosting" ]] \
  || fail 'install the VPS site-hosting package before provisioning this site'
"$site_hosting" discover >/dev/null || fail 'the shared public edge is not ready for site provisioning'

public_key=''
IFS= read -r public_key < "$1" || [[ -n "$public_key" ]]
public_key="${public_key%$'\r'}"
[[ "$public_key" =~ ^ssh-ed25519[[:space:]]+[A-Za-z0-9+/=]+[[:space:]]+[A-Za-z0-9._@+-]+$ ]] \
  || fail 'expected one Ed25519 public key with a simple comment'
ssh-keygen -lf "$1" >/dev/null || fail 'the public key file is invalid'

for tool in getent id useradd usermod grep tr install mktemp visudo sudo openssl ssh-keygen sshd systemctl cp chown chmod; do
  command -v "$tool" >/dev/null 2>&1 || fail "required command is missing: $tool"
done

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
for file in update-profile-site.sh docker-compose.yml site-manifest.json; do
  [[ -s "$script_dir/$file" && ! -L "$script_dir/$file" ]] \
    || fail "required profile deployment asset is missing or unsafe: $file"
done
for tool in docker flock; do
  command -v "$tool" >/dev/null 2>&1 || fail "required command is missing: $tool"
done
docker compose version >/dev/null 2>&1 || fail 'Docker Compose v2 is required'

generated_password="$(openssl rand -hex 32)"
password_hash="$(openssl passwd -6 "$generated_password")"
unset generated_password
[[ -n "$password_hash" ]] || fail 'could not prepare an unguessable account password'

if getent passwd profile-deploy >/dev/null; then
  if id -nG profile-deploy | tr ' ' '\n' | grep -Eq '^(root|sudo|docker)$'; then
    fail 'existing profile-deploy account has a privileged supplementary group'
  fi
  usermod --password "$password_hash" --shell /bin/bash profile-deploy
else
  useradd --create-home --home-dir /home/profile-deploy --user-group \
    --shell /bin/bash --password "$password_hash" profile-deploy
fi
unset password_hash

ssh_dir='/home/profile-deploy/.ssh'
authorized_keys="$ssh_dir/authorized_keys"
authorized_key='restrict,command="/usr/local/libexec/profile-site-ssh-bridge" '"$public_key"
install -d -o profile-deploy -g profile-deploy -m 0700 "$ssh_dir"
if [[ -e "$authorized_keys" ]]; then
  mapfile -t existing_keys < "$authorized_keys"
  [[ "${#existing_keys[@]}" == 1 && "${existing_keys[0]}" == "$authorized_key" ]] \
    || fail 'unexpected authorized_keys content; inspect it before retrying setup'
else
  printf '%s\n' "$authorized_key" > "$authorized_keys"
fi
chown profile-deploy:profile-deploy "$authorized_keys"
chmod 0600 "$authorized_keys"

profile_root='/opt/hooman-profile'
profile_deployment_dir="$profile_root/deployment"
install -d -o root -g root -m 0755 "$profile_root" "$profile_deployment_dir"
install -o root -g root -m 0755 "$script_dir/update-profile-site.sh" \
  "$profile_deployment_dir/update-profile-site.sh"
install -o root -g root -m 0644 "$script_dir/docker-compose.yml" \
  "$profile_root/docker-compose.yml"
install -o root -g root -m 0644 "$script_dir/site-manifest.json" \
  "$profile_root/site-manifest.json"

install -d -o root -g root -m 0755 /usr/local/libexec
cat > /usr/local/libexec/profile-site-ssh-bridge <<'BRIDGE'
#!/usr/bin/env bash
set -Eeuo pipefail

fail() {
  printf 'Profile deployment refused: %s\n' "$*" >&2
  exit 64
}

original_command="${SSH_ORIGINAL_COMMAND:-}"
[[ "$original_command" =~ ^deploy-profile[[:space:]]([0-9a-f]{40})$ ]] \
  || fail 'expected deploy-profile followed by one full commit SHA'
exec /usr/bin/sudo -n /usr/local/sbin/profile-site-deploy-root "${BASH_REMATCH[1]}"
BRIDGE
chown root:root /usr/local/libexec/profile-site-ssh-bridge
chmod 0755 /usr/local/libexec/profile-site-ssh-bridge

cat > /usr/local/sbin/profile-site-deploy-root <<'ROOT_DEPLOY'
#!/usr/bin/env bash
set -Eeuo pipefail

fail() {
  printf 'Profile deployment refused: %s\n' "$*" >&2
  exit 64
}

[[ "$EUID" == 0 ]] || fail 'root privileges are required'
[[ "$#" == 1 && "$1" =~ ^[0-9a-f]{40}$ ]] \
  || fail 'pass exactly one full 40-character commit SHA'
updater='/opt/hooman-profile/deployment/update-profile-site.sh'
[[ -x "$updater" ]] || fail "profile updater is missing: $updater"
exec /bin/bash "$updater" "$1"
ROOT_DEPLOY
chown root:root /usr/local/sbin/profile-site-deploy-root
chmod 0755 /usr/local/sbin/profile-site-deploy-root

sudoers_tmp="$(mktemp)"
sshd_backup=''
cleanup() {
  rm -f -- "$sudoers_tmp"
  [[ -z "$sshd_backup" ]] || rm -f -- "$sshd_backup"
}
trap cleanup EXIT
printf '%s\n' \
  'profile-deploy ALL=(root) NOPASSWD: /usr/local/sbin/profile-site-deploy-root *' \
  > "$sudoers_tmp"
visudo -cf "$sudoers_tmp" >/dev/null || fail 'generated sudoers rule did not validate'
install -o root -g root -m 0440 "$sudoers_tmp" /etc/sudoers.d/profile-site-deploy

sshd_config='/etc/ssh/sshd_config'
sshd_backup="$(mktemp)"
cp --preserve=all "$sshd_config" "$sshd_backup"
if grep -Fq '# BEGIN profile-site-deploy authentication' "$sshd_config"; then
  grep -Fxq 'Match User profile-deploy' "$sshd_config" \
    && grep -Fxq '    PasswordAuthentication no' "$sshd_config" \
    && grep -Fxq '    KbdInteractiveAuthentication no' "$sshd_config" \
    || fail 'existing profile-deploy SSH restriction is incomplete; inspect sshd_config'
else
  cat >> "$sshd_config" <<'SSHD'

# BEGIN profile-site-deploy authentication
Match User profile-deploy
    PasswordAuthentication no
    KbdInteractiveAuthentication no
# END profile-site-deploy authentication
SSHD
fi

if ! sshd -t; then
  cp --preserve=all "$sshd_backup" "$sshd_config"
  fail 'sshd rejected the profile-deploy restriction; restored the previous configuration'
fi
if ! systemctl reload ssh; then
  cp --preserve=all "$sshd_backup" "$sshd_config"
  systemctl reload ssh || true
  fail 'could not reload ssh; restored the previous configuration'
fi
effective_ssh_config="$(sshd -T -C user=profile-deploy,host=localhost,addr=127.0.0.1)"
if ! grep -Fxq 'passwordauthentication no' <<<"$effective_ssh_config" \
  || ! grep -Fxq 'kbdinteractiveauthentication no' <<<"$effective_ssh_config"; then
  cp --preserve=all "$sshd_backup" "$sshd_config"
  systemctl reload ssh || true
  fail 'profile-deploy password authentication remained enabled; restored the previous configuration'
fi

printf 'Restricted profile deployment access installed for profile-deploy.\n'
printf 'After the host site-hosting service is installed and approved, register this site with:\n'
printf '  /usr/local/sbin/site-hosting route-add /opt/hooman-profile/site-manifest.json\n'
