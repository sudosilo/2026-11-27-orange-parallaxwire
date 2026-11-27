#!/data/data/com.termux/files/usr/bin/bash
# Deploys the relay to Railway and saves its address to the repo.
railway(){ proot -b "$PREFIX/etc/resolv.conf:/etc/resolv.conf" railway "$@"; }
REPO=sudosilo/2026-11-27-orange-parallaxwire
cd "$(dirname "$0")" || exit 1
pwd
grab(){ grep -oE '[a-z0-9.-]+\.up\.railway\.app' | head -1; }
if railway status >/dev/null 2>&1; then echo "Railway project already linked."
else railway init -n 2026-11-27-orange-parallaxwire || { echo "STOPPED at railway init"; exit 1; }; fi
railway add -s relay >/dev/null 2>&1 || railway add --service relay >/dev/null 2>&1 || true
echo "Uploading relay..."
railway up -s relay --detach || railway up --service relay --detach || railway up --detach || { echo "STOPPED at railway up"; exit 1; }
D=$(railway domain -s relay 2>&1 | grab)
[ -z "$D" ] && D=$(railway domain --service relay 2>&1 | grab)
[ -z "$D" ] && D=$(railway domain 2>&1 | grab)
[ -z "$D" ] && D=$(railway status --json 2>/dev/null | grab)
[ -z "$D" ] && { echo "STOPPED: no relay address came back from Railway"; exit 1; }
SHA=$(gh api "repos/$REPO/contents/relay-url.txt" -q .sha 2>/dev/null)
B64=$(printf '%s' "$D" | base64 | tr -d '\n')
if [ -n "$SHA" ]; then gh api -X PUT "repos/$REPO/contents/relay-url.txt" -f message="Relay URL" -f content="$B64" -f sha="$SHA" >/dev/null
else gh api -X PUT "repos/$REPO/contents/relay-url.txt" -f message="Relay URL" -f content="$B64" >/dev/null; fi || { echo "STOPPED saving address to GitHub"; exit 1; }
echo "RELAY ADDRESS: $D"
