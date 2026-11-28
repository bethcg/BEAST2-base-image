#!/usr/bin/env bash
# Run one BEAST 2 analysis end to end: MCMC -> convergence summary -> MCC tree.
#
# Configure with environment variables (or set them in the Renku job launcher):
#   XML       path to the BEAST 2 XML file                (required, or first argument)
#   OUT_DIR   where outputs are written                    (default: results/<xml name>-seed<SEED>)
#   SEED      MCMC seed                                    (default: random)
#   THREADS   BEAST threads                                (default: number of CPUs)
#   BURNIN    burn-in in percent for summaries             (default: 10)
#   HEIGHTS   TreeAnnotator node-height method, e.g. median (default: CA, common ancestor)
#   BEAGLE    1 to use BEAGLE, 0 to disable                (default: 1)
#   RESUME    1 to resume from an existing .state file     (default: 0)
#
# Example:  XML=analyses/my_analysis.xml SEED=1 run_beast.sh
set -euo pipefail

XML="${XML:-${1:-}}"
if [ -z "$XML" ] || [ ! -f "$XML" ]; then
  echo "Usage: XML=path/to/analysis.xml run_beast.sh   (file not found: '${XML}')" >&2
  exit 2
fi
XML="$(readlink -f "$XML")"
NAME="$(basename "$XML" .xml)"
SEED="${SEED:-$RANDOM}"
THREADS="${THREADS:-$(nproc)}"
BURNIN="${BURNIN:-10}"
OUT_DIR="${OUT_DIR:-results/${NAME}-seed${SEED}}"

# Make sure the packages the XML may need are present (no-op when installed).
SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"
"$SCRIPT_DIR/install-beast-packages" "$(dirname "$XML")/beast-packages.txt" \
  || echo "WARNING: some BEAST packages could not be installed" >&2

mkdir -p "$OUT_DIR"
cd "$OUT_DIR"
echo "== BEAST 2: $XML  seed=$SEED threads=$THREADS out=$(pwd)"

args=(-seed "$SEED" -threads "$THREADS")
[ "${BEAGLE:-1}" = "1" ] && args+=(-beagle)
if [ "${RESUME:-0}" = "1" ]; then args+=(-resume); else args+=(-overwrite); fi
beast "${args[@]}" "$XML" 2>&1 | tee beast.out

# Summaries for every trace log and tree file the analysis wrote.
for log in *.log; do
  [ -f "$log" ] || continue
  echo "== loganalyser $log"
  loganalyser -b "$BURNIN" "$log" | tee "${log%.log}.convergence.txt"
done
for trees in *.trees; do
  [ -f "$trees" ] || continue
  echo "== treeannotator $trees"
  ta_args=(-burnin "$BURNIN")
  [ -n "${HEIGHTS:-}" ] && ta_args+=(-height "$HEIGHTS")
  treeannotator "${ta_args[@]}" "$trees" "${trees%.trees}.mcc.tree"
done
echo "== Done. Outputs in $(pwd)"
