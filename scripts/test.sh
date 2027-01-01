#!/usr/bin/env bash
# Check HTTPS, redirects, private origin, headers and edge caching on the live stack.
source "$(dirname "$0")/common.sh"
DOMAIN="$(output DistributionDomain)"
BUCKET="$(output BucketName)"
URL="$(output WebsiteURL)"
fails=0

check() { # description, actual, expected-regex
  if grep -qiE -- "$3" <<<"$2"; then echo "PASS  $1"
  else echo "FAIL  $1 (got: $(head -c 200 <<<"$2"))"; fails=$((fails+1)); fi
}
status() { curl -s -o /dev/null -w '%{http_code}' "$1"; }
headers() { curl -s -D - -o /dev/null -H 'Accept-Encoding: br,gzip' "$1"; }

check "HTTPS home page returns 200"   "$(status "$URL/")" '^200$'
check "HTTP redirects to HTTPS"       "$(status "http://$DOMAIN/")" '^301$'
check "Direct S3 access is blocked"   "$(status "https://$BUCKET.s3.$REGION.amazonaws.com/index.html")" '^403$'
check "/about/ serves its index page" "$(status "$URL/about/")" '^200$'
check "Missing page returns 404"      "$(status "$URL/nope.html")" '^404$'

H="$(headers "$URL/")"
check "HSTS header"                   "$H" 'strict-transport-security'
check "Content-Security-Policy"       "$H" 'content-security-policy'

headers "$URL/assets/styles.v1.css" >/dev/null   # warm the edge
A="$(headers "$URL/assets/styles.v1.css")"
check "Asset has 1-year cache header" "$A" 'max-age=31536000'
check "Asset is compressed"           "$A" 'content-encoding: (br|gzip)'
check "Asset is an edge cache hit"    "$A" 'x-cache: (Hit|RefreshHit) from cloudfront'

echo
echo "Edge location: $(grep -i '^x-amz-cf-pop' <<<"$A" | tr -d '\r' | awk '{print $2}')"
echo "Timing for $URL/"
curl -s -o /dev/null -w '  DNS %{time_namelookup}s | TLS %{time_appconnect}s | first byte %{time_starttransfer}s | total %{time_total}s\n' "$URL/"
[[ $fails -eq 0 ]] && echo "All checks passed" || { echo "$fails check(s) failed"; exit 1; }
