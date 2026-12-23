#!/usr/bin/env bash
# Fail if anything that looks personal or secret is in the repo.
# Ported from stujay/omarchy-kit's checks/scan.sh (same regex set, shared denylist)
# so both public forks get the same automated gate before anything reaches GitHub.
cd "$(dirname "$0")/.." || exit 1
files=$(git ls-files -co --exclude-standard | grep -v '^checks/scan.sh$')
bad=0
check() { # label, regex
  local hit
  hit=$(grep -nIiE -e "$2" $files 2>/dev/null)
  [ -z "$hit" ] || { echo "== $1"; echo "$hit" | cut -c1-160; bad=1; }
}
check "email address" '[a-z0-9._%+-]+@[a-z0-9-]+\.(com|net|org|io|co|au|th)\b'
check "private or tailnet IP" '\b(10\.[0-9]+|192\.168|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])|172\.(1[6-9]|2[0-9]|3[01]))\.[0-9]+\.[0-9]+\b'
check "tailnet name" '\.ts\.net'
check "key or token" '(sk-[a-z0-9_-]{16,}|ghp_[a-z0-9]{20,}|AIza[a-z0-9_-]{30,}|BEGIN [A-Z ]*PRIVATE KEY|(api[_-]?key|token|secret|password)["'"'"']?[[:space:]]*[:=][[:space:]]*["'"'"'][^"'"'"']{8,})'
check "home folder path" '/(home|Users)/[a-z]'
deny=${SETUP_DENYLIST:-$HOME/.config/omarchy-kit/denylist.txt}
if [ -s "$deny" ]; then
  hit=$(grep -nIiwF -f "$deny" $files 2>/dev/null)
  [ -z "$hit" ] || { echo "== private word"; echo "$hit" | cut -c1-160; bad=1; }
else
  echo "note: no private word list at $deny"
fi
[ $bad = 0 ] && echo "scan clean" || echo "scan FAILED"
exit $bad
