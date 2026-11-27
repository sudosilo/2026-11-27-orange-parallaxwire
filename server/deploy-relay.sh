#!/data/data/com.termux/files/usr/bin/bash
# Deploys the relay to Railway and saves its address to the repo.
railway(){ timeout 180 proot -b "$PREFIX/etc/resolv.conf:/etc/resolv.conf" railway "$@"; }
REPO=sudosilo/2026-11-27-orange-parallaxwire
cd "$(dirname "$0")" || exit 1
LOG="${TMPDIR:-$PREFIX/tmp}/pw-deploy.log"
putfile(){ local SHA B64; SHA=$(gh api "repos/$REPO/contents/$1" -q .sha 2>/dev/null); B64=$(base64 < "$2" | tr -d '\n')
  if [ -n "$SHA" ]; then gh api -X PUT "repos/$REPO/contents/$1" -f message="$3" -f content="$B64" -f sha="$SHA" >/dev/null
  else gh api -X PUT "repos/$REPO/contents/$1" -f message="$3" -f content="$B64" >/dev/null; fi; }
sendlog(){ sed -r 's/\x1b\[[0-9;?]*[a-zA-Z]//g' "$LOG" > "$LOG.clean" 2>/dev/null; putfile server/deploy-log.txt "$LOG.clean" "Relay deploy log" || echo "Could not upload log"; }
trap sendlog EXIT
exec > >(tee "$LOG") 2>&1
date; uname -a; command -v railway proot gh
step(){ echo "== $1"; sendlog; }
step start
railway --version
pwd
grab(){ grep -oE '[a-z0-9.-]+\.up\.railway\.app' | head -1; }
step status
if railway status 2>&1 | tee /dev/stderr | grep -qiE "project:"; then echo "Railway project already linked."
else railway init -n 2026-11-27-orange-parallaxwire < /dev/null || { echo "STOPPED at railway init"; exit 1; }; fi
step add
railway add -s relay < /dev/null || railway add --service relay < /dev/null || true
step up
railway up -s relay --detach || railway up --service relay --detach || railway up --detach || { echo "STOPPED at railway up"; exit 1; }
step domain
D=$(railway domain -s relay 2>&1 | grab)
[ -z "$D" ] && D=$(railway domain --service relay 2>&1 | grab)
[ -z "$D" ] && D=$(railway domain 2>&1 | grab)
[ -z "$D" ] && D=$(railway status --json 2>/dev/null | grab)
[ -z "$D" ] && { echo "STOPPED: no relay address came back from Railway"; exit 1; }
printf '%s' "$D" > relay.txt
putfile relay-url.txt relay.txt "Relay URL" || { echo "STOPPED saving address to GitHub"; exit 1; }
echo "RELAY ADDRESS: $D"
