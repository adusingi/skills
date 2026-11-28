#!/usr/bin/env bash
# site-search.sh — query a site's Cloudflare "Search for Agents" endpoint.
#
# Usage:
#   site-search.sh probe <domain|url>             # does the site have /.well-known/search?
#   site-search.sh query <domain|url> "<query>" [out.md]
#
# probe: prints the endpoint URL and exits 0, or exits 2 when the site has none.
# query: saves the Markdown results to out.md (default: a temp file), then prints
#        the file path and the result headings (path + score), one per line.
#        Exits 2 when the site has no endpoint, 1 on any other failure.
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }

host_of() {
  local s="${1#*://}"
  s="${s%%/*}"
  [ -n "$s" ] || die "empty domain"
  printf '%s' "$s"
}

# Find the endpoint. First the agent:endpoint meta tag on the home page
# (authoritative, and it follows redirects to the canonical host), then a
# direct test of /.well-known/search.
discover() {
  local host="$1" endpoint
  endpoint=$(curl -sL -m 15 "https://$host/" 2>/dev/null \
    | grep -o '<meta name="agent:endpoint" content="[^"]*"' \
    | head -1 | sed 's/.*content="//; s/"$//' || true)
  if [ -n "$endpoint" ]; then
    printf '%s' "${endpoint%%\?*}"
    return 0
  fi
  local ctype
  ctype=$(curl -s -m 15 -o /dev/null -w '%{http_code} %{content_type}' \
    --get --data-urlencode "q=test" "https://$host/.well-known/search" || true)
  case "$ctype" in
    "200 text/markdown"*) printf 'https://%s/.well-known/search' "$host"; return 0 ;;
  esac
  return 2
}

cmd="${1:-}"; shift || true
case "$cmd" in
  probe)
    [ $# -ge 1 ] || die "usage: site-search.sh probe <domain>"
    host=$(host_of "$1")
    if ep=$(discover "$host"); then echo "$ep"; else echo "no search endpoint on $host" >&2; exit 2; fi
    ;;
  query)
    [ $# -ge 2 ] || die "usage: site-search.sh query <domain> \"<query>\" [out.md]"
    host=$(host_of "$1"); q="$2"
    out="${3:-$(mktemp -t site-search).md}"
    if ! ep=$(discover "$host"); then echo "no search endpoint on $host" >&2; exit 2; fi
    code=$(curl -s -m 30 -o "$out" -w '%{http_code}' --get --data-urlencode "q=$q" "$ep")
    [ "$code" = "200" ] || die "HTTP $code from $ep (body in $out)"
    echo "results: $out ($(wc -c <"$out" | tr -d ' ') bytes)"
    grep -E '^## .*\(score: [0-9.]+\)$' "$out" || echo "(no hits)"
    ;;
  *)
    sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'
    [ -z "$cmd" ] || exit 1
    ;;
esac
