#!/usr/bin/env bash
set -Eeuo pipefail

fail() {
  printf 'Profile deployment refused: %s\n' "$*" >&2
  exit 1
}

revision="${1:-}"
[[ "$revision" =~ ^[0-9a-f]{40}$ ]] \
  || fail 'pass a full 40-character commit SHA from HoomanJCode/hoomanjcode.github.io'
[[ "$EUID" == 0 ]] || fail 'run this script as root'

for tool in curl tar find cp ln mv mktemp chmod dirname rm grep install flock docker; do
  command -v "$tool" >/dev/null 2>&1 || fail "required command is missing: $tool"
done
docker compose version >/dev/null 2>&1 || fail 'Docker Compose v2 is required'

profile_dir='/opt/hooman-profile'
releases_dir="$profile_dir/releases"
release_dir="$releases_dir/$revision"
compose_file="$profile_dir/docker-compose.yml"
site_hosting='/usr/local/sbin/site-hosting'
archive=''
extract_dir=''
stage_dir=''
link_tmp="$profile_dir/.current.$$.tmp"
rollback_link="$profile_dir/.current.rollback.$$.tmp"
previous_current=''
current_switched=0

cleanup() {
  if [[ "$current_switched" == 1 ]]; then
    if [[ -n "$previous_current" ]]; then
      ln -s -- "$previous_current" "$rollback_link" \
        && mv -Tf -- "$rollback_link" "$profile_dir/current" || true
    else
      rm -f -- "$profile_dir/current"
    fi
    docker compose --project-name hooman-profile --file "$profile_dir/docker-compose.yml" \
      up -d >/dev/null 2>&1 || true
    "$site_hosting" reconcile >/dev/null 2>&1 || true
    printf 'Profile update failed; restored the previous active release.\n' >&2
  fi
  [[ -z "$archive" ]] || rm -f -- "$archive"
  [[ -z "$extract_dir" ]] || rm -rf -- "$extract_dir"
  [[ -z "$stage_dir" ]] || rm -rf -- "$stage_dir"
  rm -f -- "$link_tmp"
  rm -f -- "$rollback_link"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

install -d -m 0755 "$profile_dir" "$releases_dir"
exec 9>"$profile_dir/.deploy.lock"
flock -n 9 || fail 'another profile deployment is already running'

[[ -s "$compose_file" && ! -L "$compose_file" ]] || fail 'profile Compose file is missing or unsafe'
[[ -s "$profile_dir/site-manifest.json" && ! -L "$profile_dir/site-manifest.json" ]] \
  || fail 'profile site manifest is missing or unsafe'
[[ -x "$site_hosting" && ! -L "$site_hosting" ]] || fail 'host site-hosting service is missing or unsafe'
grep -Fq 'container_name: hooman_profile_site' "$compose_file" \
  || fail 'profile Compose file does not define the dedicated container'
grep -Fq '"hostname": "hooman.jlpr.ir"' "$profile_dir/site-manifest.json" \
  || fail 'profile site manifest does not define its hostname'
grep -Fq '"container": "hooman_profile_site"' "$profile_dir/site-manifest.json" \
  || fail 'profile site manifest does not define its dedicated container'
grep -Fq '"upstream": "profile"' "$profile_dir/site-manifest.json" \
  || fail 'profile site manifest does not define its shared-network alias'
"$site_hosting" list | grep -Eq '"site_id"[[:space:]]*:[[:space:]]*"hooman-profile"' \
  || fail 'profile hostname is not registered with the host site-hosting service'
docker compose --project-name hooman-profile --file "$compose_file" config --quiet

if [[ -e "$profile_dir/current" && ! -L "$profile_dir/current" ]]; then
  fail 'hooman-profile/current exists but is not a symlink; refusing to replace it'
fi
if [[ -L "$profile_dir/current" ]]; then
  previous_current="$(readlink -- "$profile_dir/current")"
  [[ "$previous_current" =~ ^releases/[0-9a-f]{40}$ ]] \
    || fail 'existing current symlink does not point to a managed profile release'
fi

archive="$(mktemp /tmp/hooman-profile-site.XXXXXX.tar.gz)"
extract_dir="$(mktemp -d "$profile_dir/.extract.XXXXXX")"
curl --fail --silent --show-error --location \
  --proto '=https' --proto-redir '=https' --connect-timeout 15 --max-time 180 \
  "https://codeload.github.com/HoomanJCode/hoomanjcode.github.io/tar.gz/$revision" \
  --output "$archive"
[[ -s "$archive" ]] || fail 'GitHub returned an empty profile archive'
if tar -tzf "$archive" | grep -Eq '(^/|(^|/)\.\.(/|$))'; then
  fail 'profile archive contains an unsafe path'
fi
tar --no-same-owner --no-same-permissions --strip-components=1 \
  -xzf "$archive" -C "$extract_dir"
source_dir="$extract_dir"

if [[ ! -d "$release_dir" ]]; then
  stage_dir="$(mktemp -d "$releases_dir/.staging.XXXXXX")"
  [[ -f "$source_dir/index.html" ]] \
    || fail 'archive did not contain the expected static site'

  # Copy only public runtime assets; deployment scripts and configuration stay
  # outside the file-server root. Reject symlinks in every copied path.
  for path in index.html project-page.html assets css js projects vendor \
    robots.txt sitemap.xml site.webmanifest; do
    [[ -e "$source_dir/$path" ]] || fail "required profile asset is missing: $path"
    if find "$source_dir/$path" -type l -print -quit | grep -q .; then
      fail "profile assets may not contain symbolic links: $path"
    fi
    cp -a -- "$source_dir/$path" "$stage_dir/"
  done

  find "$stage_dir" -type d -exec chmod 0755 {} +
  find "$stage_dir" -type f -exec chmod 0644 {} +
  mv -- "$stage_dir" "$release_dir"
  stage_dir=''
elif [[ ! -f "$release_dir/index.html" ]]; then
  fail "installed profile revision is incomplete: $revision"
fi

ln -s "releases/$revision" "$link_tmp"
mv -Tf -- "$link_tmp" "$profile_dir/current"
current_switched=1

docker compose --project-name hooman-profile --file "$profile_dir/docker-compose.yml" config --quiet
docker compose --project-name hooman-profile --file "$profile_dir/docker-compose.yml" up -d --remove-orphans

health=''
for attempt in {1..36}; do
  health="$(docker inspect --format '{{.State.Health.Status}}' hooman_profile_site 2>/dev/null || true)"
  [[ "$health" == healthy ]] && break
  sleep 5
done
[[ "$health" == healthy ]] || fail "dedicated profile container is not healthy (state: ${health:-missing})"

"$site_hosting" reconcile
current_switched=0

printf 'Profile site now serves GitHub revision %s from %s\n' "$revision" "$release_dir"
