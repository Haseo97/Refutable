#!/usr/bin/env bash
# Deploy Refutable to a gno.land network: framework first, then the paper.
#
#   tools/deploy.sh mainnet            # dry run: balance + gas/fee simulation only
#   CONFIRM=yes tools/deploy.sh mainnet  # simulate, then broadcast both packages
#
# Networks: mainnet (gnoland-1) or onyx (onyx-1). Key: $KEY (default "refutable").
# Override the RPC with $REMOTE, e.g. REMOTE=https://rpc.onbloc.xyz:443 while
# the public pool lags behind a chain upgrade.
# Under the inert code-submission policy a package is stored on submission and
# enabled later by the approval oracle; watch it with tools/gpas_watch.py.
set -euo pipefail
export PATH="$HOME/gno19bin:$PATH"   # mainnet runs gno v1.9.0 since block 2300800

case "${1:-}" in
  mainnet) CHAIN=gnoland-1; REMOTE=${REMOTE:-https://rpc.gno.land:443}; GPAS=https://gpas.gno.land ;;
  onyx)    CHAIN=onyx-1;    REMOTE=${REMOTE:-https://rpc.onyx.testnets.gno.land:443}; GPAS=https://gpas.onyx.testnets.gno.land ;;
  *) echo "usage: [CONFIRM=yes] $0 mainnet|onyx" >&2; exit 2 ;;
esac
KEY=${KEY:-refutable}
ADDR=g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch
# Native Windows tools (gnokey) need C:/... paths, not MSYS /c/... ones.
ROOT=$(cd "$(dirname "$0")/.." && (pwd -W 2>/dev/null || pwd))
PKGS=(
  "gno.land/p/$ADDR/refutable|$ROOT/p/refutable"
  "gno.land/r/$ADDR/refutable/treasury|$ROOT/r/treasury"
)

# status prints live, parked (submitted, waiting for the approval oracle) or absent.
status() {
  gnokey query vm/qpkgmeta_json -data "$1" -remote "$REMOTE" 2>&1 | grep -o '"status":"[a-z]*"' | cut -d'"' -f4
}

echo "== network $CHAIN via $REMOTE, key $KEY"
echo "balance: $(gnokey query bank/balances/$ADDR -remote "$REMOTE" 2>&1 | tail -1)"

echo "== tests"
(cd "$ROOT" && gno test ./p/refutable ./r/treasury)

for entry in "${PKGS[@]}"; do
  path=${entry%%|*}; dir=${entry#*|}
  st=$(status "$path")
  if [ "$st" != "absent" ]; then
    echo "== $path is ${st:-unknown} on $CHAIN, skipping"; continue
  fi
  echo "== simulate $path"
  sim=$(echo "" | gnokey maketx addpkg -pkgpath "$path" -pkgdir "$dir" \
    -gas-fee 200000ugnot -gas-wanted 150000000 -simulate only \
    -chainid $CHAIN -remote "$REMOTE" -insecure-password-stdin $KEY 2>&1) || true
  if ! grep -q "^OK!" <<<"$sim"; then
    echo "simulation FAILED:"; echo "$sim" | tail -15; exit 1
  fi
  used=$(grep -o "GAS USED: *[0-9]*" <<<"$sim" | grep -o "[0-9]*$")
  wanted=$(( used * 13 / 10 ))           # 30% headroom
  fee=$(( wanted / 1000 * 2 ))           # 2x the current 1ugnot/1000gas price
  echo "   gas used $used -> gas-wanted $wanted, gas-fee ${fee}ugnot"
  if [ "${CONFIRM:-}" != "yes" ]; then
    echo "   (dry run: set CONFIRM=yes to broadcast)"; continue
  fi
  echo "== broadcast $path"
  out=$(echo "" | gnokey maketx addpkg -pkgpath "$path" -pkgdir "$dir" \
    -gas-fee ${fee}ugnot -gas-wanted $wanted -broadcast \
    -chainid $CHAIN -remote "$REMOTE" -insecure-password-stdin $KEY 2>&1) || true
  echo "$out" | grep -E "^(OK!|GAS|HEIGHT|TX HASH|STORAGE|INFO)" || true
  if ! grep -q "^OK!" <<<"$out"; then
    echo "broadcast FAILED:"; echo "$out" | tail -15; exit 1
  fi
  echo "   status now: $(status "$path")"
done

echo "balance: $(gnokey query bank/balances/$ADDR -remote "$REMOTE" 2>&1 | tail -1)"
echo "watch: python $ROOT/tools/gpas_watch.py $GPAS ${PKGS[0]%%|*} ${PKGS[1]%%|*}"
