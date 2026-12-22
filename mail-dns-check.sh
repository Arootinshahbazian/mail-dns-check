#!/usr/bin/env bash
# Check a domain's mail DNS: MX, SPF, DKIM, DMARC, PTR of the mail server and DNS blocklists.
# Usage: ./mail-dns-check.sh example.com [dkim-selector ...]
#        ./mail-dns-check.sh example.com default google selector1
set -u

DOMAIN="${1:-}"; shift || true
[ -n "$DOMAIN" ] || { echo "Usage: $0 domain [dkim-selector ...]"; exit 1; }
SELECTORS="${*:-default google selector1 selector2 k1 mail dkim}"
RESOLVER="${RESOLVER:-1.1.1.1}"
DNSBLS="${DNSBLS:-zen.spamhaus.org bl.spamcop.net b.barracudacentral.org}"

command -v dig >/dev/null || { echo "dig not found (install dnsutils / bind-utils)"; exit 1; }
q() { dig +short @"$RESOLVER" "$@" 2>/dev/null; }
ok()   { printf '  \e[32m[OK]\e[0m   %s\n' "$*"; }
warn() { printf '  \e[33m[WARN]\e[0m %s\n' "$*"; ISSUES=$((ISSUES+1)); }
hdr()  { printf '\n\e[1m%s\e[0m\n' "$*"; }
ISSUES=0

echo "Mail DNS check for $DOMAIN (resolver $RESOLVER)"

hdr "MX"
MX=$(q MX "$DOMAIN" | sort -n)
if [ -z "$MX" ]; then warn "No MX record"; else echo "$MX" | sed 's/^/  /'; fi

hdr "SPF"
SPF=$(q TXT "$DOMAIN" | tr -d '"' | grep -i '^v=spf1' || true)
case "$(echo "$SPF" | grep -c . )" in
  0) warn "No SPF record" ;;
  1) ok "$SPF"
     echo "$SPF" | grep -q -- '+all' && warn "SPF ends with +all (anyone may send as you)"
     echo "$SPF" | grep -qE -- '[~-]all' || warn "SPF has no ~all or -all at the end" ;;
  *) warn "More than one SPF record (only one is allowed):"; echo "$SPF" | sed 's/^/    /' ;;
esac

hdr "DKIM"
found=0
for s in $SELECTORS; do
  rec=$(q TXT "$s._domainkey.$DOMAIN" | tr -d '"' | tr -d ' ')
  if echo "$rec" | grep -qi 'p='; then ok "Selector '$s' has a key (${#rec} chars)"; found=1; fi
done
[ $found -eq 1 ] || warn "No DKIM key found for selectors: $SELECTORS (pass your selector as an argument)"

hdr "DMARC"
DMARC=$(q TXT "_dmarc.$DOMAIN" | tr -d '"')
if [ -z "$DMARC" ]; then warn "No DMARC record"
else
  ok "$DMARC"
  echo "$DMARC" | grep -qi 'p=none' && echo "  (p=none only monitors; move to quarantine/reject once reports look clean)"
fi

hdr "Mail server IPs: PTR and blocklists"
for host in $(echo "$MX" | awk '{print $2}'); do
  for ip in $(q A "$host"); do
    ptr=$(q -x "$ip" | sed 's/\.$//')
    back=$(q A "$ptr" | grep -Fx "$ip" || true)
    if [ -z "$ptr" ]; then warn "$host $ip has no PTR"
    elif [ -z "$back" ]; then warn "$host $ip PTR $ptr does not resolve back to the IP"
    else ok "$host $ip PTR $ptr (forward-confirmed)"; fi
    rev=$(echo "$ip" | awk -F. '{print $4"."$3"."$2"."$1}')
    for bl in $DNSBLS; do
      res=$(q A "$rev.$bl")
      if echo "$res" | grep -q '^127\.255\.255\.'; then
        echo "  [??]   $bl refused the query from resolver $RESOLVER (use RESOLVER=your-own-resolver)"
      elif [ -n "$res" ]; then warn "$ip is listed on $bl ($res)"
      else ok "$ip not listed on $bl"; fi
    done
  done
done

printf '\n\e[1mDone:\e[0m %d issue(s) found\n' "$ISSUES"
[ "$ISSUES" -eq 0 ]
