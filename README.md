# mail-dns-check

**Why is my mail going to spam or getting rejected?** This script checks the DNS side of email for a domain in one run:

- **MX** records
- **SPF**: exists, only one record, ends with `~all` / `-all`, no `+all`
- **DKIM**: looks up common selectors (or the ones you pass)
- **DMARC**: exists and what policy it uses
- **PTR** of each mail server IP, with forward confirmation (PTR → A → same IP)
- **DNS blocklists** (Spamhaus ZEN, SpamCop, Barracuda) for each mail server IP

Only needs `dig`.

```bash
chmod +x mail-dns-check.sh
./mail-dns-check.sh example.com
./mail-dns-check.sh example.com default google     # your DKIM selectors
```

```text
SPF
  [OK]   v=spf1 a mx include:_spf.google.com ~all
DKIM
  [OK]   Selector 'default' has a key (410 chars)
DMARC
  [OK]   v=DMARC1; p=quarantine; rua=mailto:dmarc@example.com
Mail server IPs: PTR and blocklists
  [WARN] mail.example.com 203.0.113.10 PTR 10-113-0-203.static.isp.net does not resolve back to the IP
  [OK]   203.0.113.10 not listed on zen.spamhaus.org
```

> Spamhaus may not answer queries sent through big public resolvers. If the blocklist check looks wrong, run it with your own resolver: `RESOLVER=127.0.0.1 ./mail-dns-check.sh example.com`.

## What to do with the results

- [Plesk Mail Setup: Mailboxes, SPF, DKIM and DMARC Done Right](https://arootinshahbazi.com/en/plesk-mail-mailboxes-spf-dkim-dmarc/)
- [Reverse DNS (PTR) for a Mail Server: Make the IP, Hostname and HELO Name Match](https://arootinshahbazi.com/en/reverse-dns-ptr-mail-server-helo-match/)
- [Check Whether Your Mail Server IP Is Blocklisted, and the Right Delisting Steps](https://arootinshahbazi.com/en/email-ip-blocklist-dnsbl-check/)
- [Test SMTP With swaks and openssl](https://arootinshahbazi.com/en/smtp-testing-swaks-openssl/)
- [Fix Email Delivery Problems in cPanel](https://arootinshahbazi.com/en/fix-cpanel-email-delivery-problems/)
- [The dig Toolkit: Check A, MX, TXT and NS Records](https://arootinshahbazi.com/en/dig-toolkit-check-dns-records-compare-resolvers/)

## License

MIT. Mail still not arriving? [arootinshahbazi.com/en/services](https://arootinshahbazi.com/en/services/)
