# 0003 — Nodes use reliable public DNS alongside provider DNS

Status: Accepted (2026-12-14)

## Context
Image pulls on the lab nodes failed intermittently. The cause was the DNS the lab
bridges hand out: Incus's dnsmasq on each bridge runs with `--strict-order` and
forwards to the HP's `/etc/resolv.conf`, which listed `127.0.0.1` first (nothing
answers there) and was not managed by `systemd-resolved` (installed but disabled).
The failure was intermittent and did not reproduce when checked later (20/20
lookups answered per bridge), so the fix removes the fragile setup instead of
chasing one trigger.

A real VPS has the same weakness in another form: provider resolvers can be slow,
rate-limited or down, and a cluster that cannot resolve a registry name cannot pull
images or start pods.

## Options
A. Provider DNS only (whatever DHCP gives).
B. Public resolvers only (1.1.1.1, 9.9.9.9), ignore the provider.
C. Public resolvers alongside provider DNS, both handled by systemd-resolved.

## Decision
C. Every node (`ansible/harden.yml`) and the HP lab host (`lab/host/dns.yml`) run
systemd-resolved with `DNS=1.1.1.1 9.9.9.9` added next to the provider's own
resolvers. Provider DNS stays useful for internal provider names; public resolvers
keep lookups working when it is slow or broken.

## Consequences
+ Image pulls and pod DNS no longer depend on one flaky resolver.
+ The same setting on nodes and on the lab host: one rule to remember.
+ Names resolve through two independent providers.
- Public resolvers see which names we look up (Cloudflare, Quad9). Acceptable for
  registry and API names; revisit if we resolve private names.
- The HP-side part (`dns.yml`, NetworkManager `dns=systemd-resolved`) is lab-only;
  real servers only need the `harden.yml` part.
