#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 ]] || { echo "Usage: $0 DATASET"; exit 2; }
cd -- "$(dirname -- "$0")"
dataset=$1
[[ $dataset =~ ^[a-zA-Z0-9_.-]+$ ]] || exit 2
data_dir=${DATA_DIR:-$HOME/Desktop/ERGASIES/FeatureConstruction2/datasets/tenfolding}
root=${RESULTS_DIR:-results_competitive_server}
base="$root/$dataset"
mkdir -p "$base"
exec 9>"$base/.lock"
flock -n 9 || { echo 'Dataset already running'; exit 1; }
k=$(python3 - "$data_dir" "$dataset" <<'PY'
import sys
from pathlib import Path
from decimal import Decimal
p,d=sys.argv[1:]; sets=[]
for i in range(1,11):
    for ext in ('train','test'):
        f=Path(p)/f'{d}_{i}.{ext}'
        with f.open() as h:
            dim=int(h.readline()); n=int(h.readline()); rows=[line.split() for line in h if line.strip()]
        if len(rows)!=n or any(len(r)!=dim+1 for r in rows): raise SystemExit(f'Invalid data format: {f}')
        if ext=='train': sets.append({Decimal(r[-1]) for r in rows})
if len(sets[0])<2 or any(s!=sets[0] for s in sets): raise SystemExit('Inconsistent training classes across folds')
print(len(sets[0]))
PY
)
for mode in sequential competitive competitive_f1 full_competitive full_competitive_f1; do
 length=200
 [[ $mode != full_* ]] || length=$((k*(200/(k-1))))
 dir="$base/$mode"; mkdir -p "$dir"
 if [[ -f $dir/summary.tsv ]]; then
   if [[ $(awk 'END{print NR-1}' "$dir/summary.tsv") == 100 ]]; then echo "Skipping completed $mode"; continue; fi
   echo "Partial results in $dir; archive this directory before restarting" >&2; exit 1
 fi
 echo "Starting $dataset $mode K=$k length=$length"
 # Separate working directory prevents concurrent classifier export collisions.
 exe=$(realpath ./QGenClass); runner=$(realpath ./runmodel.sh); data=$(realpath "$data_dir"); out=$(realpath "$dir")
 (cd "$out"; /usr/bin/time -p -o timing.txt bash "$runner" --exe "$exe" --data-dir "$data" --dataset "$dataset" --folds 10 --runs 10 --seed 1 --generations 2000 --chromosomes 500 --length "$length" --mode standard --fitness class --mutation-method standard --mutation-rate 0.05 --local none --crossover standard --termination maxiters --smote no --rule-mode "$mode" --results-dir "$out" --summary-file "$out/summary.tsv") > "$dir/experiment.log" 2>&1
 echo "Completed $dataset $mode"
done
