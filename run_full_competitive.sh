#!/bin/bash
set -euo pipefail
[[ $# -ge 1 && $# -le 2 ]] || { echo "Usage: $0 dataset [generations]"; exit 2; }
dataset=$1
gens=${2:-200}
case "$dataset" in
 texture) k=11;; penbased|optdigits) k=10;; satimage) k=6;; segment) k=7;; vehicle) k=4;; wine) k=3;; ionosphere) k=2;; *) echo 'Unknown class count; edit script first'; exit 2;;
esac
for mode in sequential competitive competitive_f1 full_competitive full_competitive_f1; do
 length=200
 if [[ $mode == full_* ]]; then length=$((k*(200/(k-1)))); fi
 dir="results_full_competitive/g${gens}/$dataset/$mode"
 mkdir -p "$dir"
 ./runmodel.sh --dataset "$dataset" --folds 10 --runs 1 --seed 1 --generations "$gens" --chromosomes 500 --length "$length" --mode standard --fitness class --mutation-method standard --mutation-rate 0.05 --local none --crossover standard --smote no --rule-mode "$mode" --results-dir "$dir" > "$dir/experiment.log" 2>&1
 echo "Completed $dataset $mode (length=$length)"
done
