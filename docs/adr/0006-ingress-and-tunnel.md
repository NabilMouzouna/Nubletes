# 0006 — Ingress with Traefik and a Cloudflare Tunnel, internal-only

Status: Accepted (2026-12-14)

## Context
Apps need a public HTTPS URL without opening inbound ports on the nodes.
The lab has no domain, and a domain is not worth setting up for a test lab.

## Options
A. Traefik (bundled with k3s) published on node ports 80/443.
B. Traefik internal-only (ClusterIP) + a Cloudflare Tunnel that dials out.
C. A cloud load balancer in front of the nodes.

## Decision
B. Traefik stays the Ingress controller, as ClusterIP (`gitops/apps/traefik-config`).
`cloudflared` runs in the cluster and forwards to `traefik.kube-system.svc`.
Apps declare an `Ingress` (host + service); Traefik routes by host.

Finding that drove this: with the default LoadBalancer Service, k3s opened ports 80 and
443 on every node and `ufw` did NOT block them (published ports skip ufw's INPUT rules).
Traefik was reachable on every node from outside the cluster, which would be a public
port on a real VPS. ClusterIP removes those listeners; verified closed on all 4 nodes.

LAB ONLY: the lab uses a Cloudflare quick tunnel (`gitops/apps/cloudflared`): a random
`*.trycloudflare.com` URL, no account, no token, no uptime guarantee, and the URL changes
when the pod restarts (read it from `kubectl -n cloudflared logs deploy/cloudflared`).
The Ingress host is a dummy (`whoami.lab.test`); the tunnel sets that Host header.

## Production (not built yet)
1. In Cloudflare Zero Trust, create a named tunnel and a public hostname
   `app.<domain>` -> `http://traefik.kube-system.svc.cluster.local:80`.
2. Seal the tunnel token (`kubeseal`, see ADR 0005) and commit it; never plain.
3. Run `cloudflared tunnel run` with `TUNNEL_TOKEN` from that Secret, 2 replicas on
   different nodes, instead of the quick-tunnel args.
4. Change the Ingress host to the real hostname.

## Consequences
+ No inbound web ports on any node; TLS terminates at Cloudflare.
+ Apps use the standard Ingress API, so a later move to another ingress path is cheap.
- Everything public depends on Cloudflare. If the tunnel is down, nothing is reachable.
- Traffic between Cloudflare and the cluster is trusted by Cloudflare (it sees plaintext).
- A single `cloudflared` replica in the lab is a single point of failure.
- Open item: SSH (22/tcp) is open to the internet on every node (`harden.yml`, key-only).
  ADR 0002 says only 51820/udp is public; either restrict SSH to wg0 or fix that wording.
