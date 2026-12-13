# 1. Incus containers for the lab

Date: 2026-12-13
Status: Accepted

## Context

The lab simulates a VPS provider: 4 "VPSes" in 3 provider zones (fake-oci,
fake-ovh, fake-contabo), each with its own network and artificial latency. It runs on a
single laptop with **7 GB of RAM**, which is also the daily desktop, and ~3 GB free on
the internal disk. The workloads are a k3s cluster (1 server, 3 agents) and the Ansible
that configures it.

## Decision

Use **Incus system containers** (not VMs) from `images:ubuntu/24.04/cloud`, defined with
OpenTofu (`lxc/incus` provider) on a btrfs pool placed on a dedicated external USB disk.
Zones are Incus bridges with NAT; latency is added with `tc netem` on the bridges.

## Why containers rather than VMs

- **Memory.** A container costs only what its processes use; there is no guest kernel,
  no fixed RAM reservation, no virtio overhead. Four VMs of 1-2 GiB would not leave room
  for the desktop on 7 GB. Here the `limits.memory` values are ceilings, not reservations.
- **Speed.** Start in seconds, cheap to destroy and recreate, which suits a
  "rebuild from code" workflow.
- **Disk.** btrfs copy-on-write shares the image across instances.
- They still behave like a VPS for our purposes: systemd, sshd, cloud-init, own IP.

## Trade-offs

- **Shared kernel.** All "VPSes" run the host kernel; no kernel-version or kernel-module
  diversity, and kernel-level bugs affect everything. Differences from real VPSes
  (usually KVM) will not be caught here.
- **Weaker isolation**, especially with the k3s settings below.
- **Fidelity gaps:** `/proc` and cgroup views, the kernel boot path, and disk and network
  drivers differ from real hardware. Final validation still needs a real server.
- **Resource contention:** memory limits are not guarantees; with ~120 MB free at
  idle on the host, running all four nodes plus the desktop can trigger the OOM killer.
- **Dependency on the host:** kernel modules (overlay, br_netfilter, wireguard, ...) and
  sysctls must be provided by the host (`lab/host/host.yml`).

## k3s-ready settings are LAB ONLY

To run k3s inside the containers we set `security.privileged=true`,
`security.nesting=true`, `linux.kernel_modules`, a `raw.lxc` with
`lxc.apparmor.profile=unconfined`, `lxc.cap.drop=` (drop nothing),
`lxc.cgroup2.devices.allow=a`, `lxc.mount.auto=proc:rw sys:rw`, and a `/dev/kmsg` device.
Together they remove most of the container isolation: root in the container is root on the
host, and AppArmor and capability limits are off. This is acceptable only on a disposable
laptop lab. **Never apply these settings to real servers or to any machine that holds data
that matters.** Production nodes must be VMs or bare metal, or at the very least
unprivileged containers.

## Consequences

The lab is cheap and fast, and its code (OpenTofu + Ansible) carries over to real VPSes
after changing the provider and inventory. Anything that depends on kernel isolation or
hardware fidelity must be re-verified on real infrastructure.
