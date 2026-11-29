#!/usr/bin/env bash
# ============================================================================
# Release the MakeCode Arcade image
# ============================================================================
# Builds ctrlaltcode/makecode-arcade from what's merged on master here and in
# ../makecode-core, checks it starts and answers, then pushes it as
# :<date>-<arcade commit>-<core commit> and :latest.
#
# The cluster runs :latest, so after a push restart the arcade (the script
# prints the command; it never changes the cluster itself).
#
# Usage:
#   ./release.sh --dry-run   build and smoke-test the image; push nothing
#   ./release.sh --yes       the same, then push it
#
# Pushing is live, so it only happens with --yes, and only when both repos
# are on a clean master that matches GitHub's. Without --yes or --dry-run
# nothing happens.
#
# Needs: Docker (logged in to Docker Hub as ctrlaltcode, for --yes), and
# makecode-arcade's build caches (built/, libs/*/built, libs/*/_locales) from
# a local `npm run build`. Without them the server tries to build the
# hardware libraries with Docker when it starts, and stops.
# ============================================================================

# One { ... } block, so editing this file while it runs can't change what runs.
{
set -euo pipefail

cd "$(dirname "$0")"

# Docker and curl live on the host when this runs in the Flatpak VS Code.
HOST=../development/checks/host
CORE=../makecode-core
IMAGE=ctrlaltcode/makecode-arcade

YES=0 DRY=0
for arg in "$@"; do
  case "$arg" in
    --yes) YES=1 ;;
    --dry-run) DRY=1 ;;
    *) echo "Unknown option: $arg (use --dry-run or --yes)" >&2; exit 2 ;;
  esac
done

if [[ $YES == 0 && $DRY == 0 ]]; then
  echo "Nothing changed. Add --dry-run to preview, or --yes to go ahead and publish."
  exit 1
fi
if [[ $YES == 1 && $DRY == 1 ]]; then
  echo "Pick one: --dry-run or --yes." >&2
  exit 2
fi

fail() { echo "❌ $*" >&2; exit 1; }

[[ -x $HOST ]] || fail "Can't find $HOST. The development repo should be next to this one."
[[ -d $CORE/.git ]] || fail "Can't find $CORE. makecode-core should be next to this repo."
[[ -d built/hexcache ]] && compgen -G "libs/*/built" >/dev/null ||
  fail "The build caches (built/hexcache, libs/*/built) are missing. Run 'npm run build' here once first."

ARCADE_SHA=$(git rev-parse --short=7 HEAD)
CORE_SHA=$(git -C "$CORE" rev-parse --short=7 HEAD)
VERSION="$(date -u +%Y.%m.%d)-$ARCADE_SHA-$CORE_SHA"
echo "== $IMAGE:$VERSION"

# ── Checks ──────────────────────────────────────────────────────────────────
for repo in . "$CORE"; do
  name=$(basename "$(cd "$repo" && pwd)")
  branch=$(git -C "$repo" rev-parse --abbrev-ref HEAD)
  if [[ $YES == 1 ]]; then
    [[ $branch == master ]] || fail "Releases go out from master only, and $name is on '$branch'. Merge the PR, then: git switch master && git pull"
    [[ -z $(git -C "$repo" status --porcelain) ]] || { git -C "$repo" status --short >&2; fail "$name has uncommitted changes (above). They aren't in the image, but commit or remove them first so it's clear what was released."; }
    git -C "$repo" fetch --quiet origin master || fail "Couldn't reach GitHub to check $name is up to date."
    [[ $(git -C "$repo" rev-parse HEAD) == $(git -C "$repo" rev-parse origin/master) ]] || fail "$name's master isn't the same as GitHub's. Run: git pull"
  else
    [[ $branch == master ]] || echo "⚠️  $name is on '$branch', not master (fine for a dry run)."
  fi
done
if [[ $YES == 1 ]]; then
  # Only "no such image" counts as not there; anything else (no network,
  # logged out) stops here, so an existing image can't be overwritten.
  if hub=$("$HOST" docker manifest inspect "$IMAGE:$VERSION" 2>&1); then
    fail "$IMAGE:$VERSION is already on Docker Hub. If :latest isn't it yet: $HOST docker tag $IMAGE:$VERSION $IMAGE:latest && $HOST docker push $IMAGE:latest"
  elif ! grep -qiE 'no such manifest|manifest unknown' <<<"$hub"; then
    echo "$hub" >&2
    fail "Couldn't check Docker Hub for $IMAGE:$VERSION (see above). Check the internet connection and docker login."
  fi
fi
"$HOST" docker info >/dev/null 2>&1 || fail "Docker isn't running. Start it and try again."

echo "== make check"
make check || fail "check failed, so nothing was built."

# ── Build ───────────────────────────────────────────────────────────────────
# The Dockerfile copies makecode-core/ and makecode-arcade/. The context is
# what's committed in both (git archive), plus this repo's build caches. Not
# node_modules (the image installs its own) or .pxt (MakeCode sign-in state).
echo "== Building $IMAGE:$VERSION"
CONTEXT=$(mktemp -d)
trap 'rm -rf "$CONTEXT"' EXIT
git -C "$CORE" archive --prefix=makecode-core/ -o "$CONTEXT/context.tar" HEAD
git archive --prefix=makecode-arcade/ -o "$CONTEXT/arcade.tar" HEAD
tar --concatenate -f "$CONTEXT/context.tar" "$CONTEXT/arcade.tar"
# shellcheck disable=SC2046 # the globs are meant to split into many folders
tar -rf "$CONTEXT/context.tar" --transform 's,^,makecode-arcade/,' built $(compgen -G "libs/*/built") $(compgen -G "libs/*/_locales")
# Only :VERSION here: :latest is tagged just before it's pushed, so a dry run
# never leaves a :latest that isn't the released image.
"$HOST" docker build -f makecode-arcade/Dockerfile -t "$IMAGE:$VERSION" - <"$CONTEXT/context.tar"

# ── Smoke test: it starts and serves the editor and the login lookup ────────
# Only this computer can reach the port.
echo "== Smoke test (the first start takes a few minutes)"
CONTAINER="makecode-arcade-release-$$"
trap 'rm -rf "$CONTEXT"; "$HOST" docker rm -f "$CONTAINER" >/dev/null 2>&1 || true' EXIT
"$HOST" docker run -d --name "$CONTAINER" -p 127.0.0.1::3232 "$IMAGE:$VERSION" >/dev/null
PORT=$("$HOST" docker port "$CONTAINER" 3232 | head -n1 | sed 's/.*://')
[[ $PORT =~ ^[0-9]+$ ]] || fail "Couldn't find the port the test container is on."
up=0
# Up to 6 minutes: the first start rebuilds MakeCode's libraries.
for _ in $(seq 1 72); do
  [[ $("$HOST" docker inspect -f '{{.State.Running}}' "$CONTAINER") == true ]] || break
  if "$HOST" curl -fsL -o /dev/null "http://127.0.0.1:$PORT/" 2>/dev/null; then up=1; break; fi
  sleep 5
done
[[ $up == 1 ]] || { "$HOST" docker logs "$CONTAINER" 2>&1 | tail -20 >&2 || true; fail "The image didn't start (no editor page). Nothing was pushed."; }
user=$("$HOST" curl -s -H 'X-authentik-uid: release-test' -H 'X-authentik-username: Test' "http://127.0.0.1:$PORT/api/user-info" || true)
[[ $user == '{"userId":"release-test","username":"Test"}' ]] || fail "/api/user-info answered '$user', not the test user. Nothing was pushed."
echo "   the editor loads and /api/user-info answers"
"$HOST" docker rm -f "$CONTAINER" >/dev/null

if [[ $DRY == 1 ]]; then
  echo "✅ Dry run done: built and tested $IMAGE:$VERSION. Nothing was pushed."
  echo "   --yes would push $IMAGE:$VERSION and tag and push it as $IMAGE:latest."
  exit 0
fi

# ── Publish ─────────────────────────────────────────────────────────────────
echo "== Pushing $IMAGE:$VERSION and :latest"
"$HOST" docker push "$IMAGE:$VERSION" || fail "Couldn't push $IMAGE:$VERSION, so nothing was released. Check docker login, then run this again."
"$HOST" docker tag "$IMAGE:$VERSION" "$IMAGE:latest"
"$HOST" docker push "$IMAGE:latest" || fail "$IMAGE:$VERSION is on Docker Hub, but :latest isn't. Finish by hand: $HOST docker push $IMAGE:latest"
echo "✅ Pushed $IMAGE:$VERSION and :latest."
echo "   The arcade runs :latest. To use it, on the server run:"
echo "   kubectl rollout restart deployment/make-code-arcade-code-club -n ctrl-alt-code"
exit 0
}
