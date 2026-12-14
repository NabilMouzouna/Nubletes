# 0002 — Our own WireGuard mesh instead of k3s built-in WireGuard

Status: Accepted (2026-12-14)

## Context
Nodes live at different providers and talk over the public internet.
k3s needs node-to-node ports (6443 API, 10250 kubelet, 8472 flannel).
Exposing those publicly is risky.

## Options
A. Our own WireGuard mesh (wg0), managed by Ansible; k3s runs on top of it.
B. k3s built-in `flannel-backend: wireguard-native` (encrypts pod traffic only).
C. A managed mesh (Tailscale / Headscale).

## Decision
A. Only UDP 51820 is open to the internet; every k3s port stays private on wg0.

## Consequences
+ Smallest attack surface: one public port.
+ The mesh is independent of k3s (usable for SSH, backups, monitoring).
- We manage keys and peers ourselves (Ansible does it).
- Adding a node = rerun wireguard.yml on all nodes.
- Full mesh = N² links; fine under ~20 nodes. Revisit beyond that (Headscale).