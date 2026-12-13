#!/usr/bin/env bash
# Apply fake provider latency (netem) on the lab bridges. Idempotent:
# only touches a bridge whose root qdisc is missing or has a different delay.
set -euo pipefail
declare -A DELAYS=( [fake-oci]=10 [fake-ovh]=15 [fake-contabo]=20 )

for br in "${!DELAYS[@]}"; do
  want="${DELAYS[$br]}"
  ip link show dev "$br" >/dev/null 2>&1 || { echo "skip $br (absent)"; continue; }
  if tc qdisc show dev "$br" root | grep -qE "netem .* delay ${want}(\.0+)?ms( |$)"; then
    continue
  fi
  tc qdisc replace dev "$br" root netem delay "${want}ms"
  echo "set $br delay ${want}ms"
done
