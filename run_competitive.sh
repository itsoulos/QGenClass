#!/bin/bash
set -euo pipefail
[[ $# -eq 1 ]] || { echo "Usage: $0 dataset"; exit 2; }
dataset=$1
for mode in sequential competitive competitive_f1; do
 dir="results_competitive/$dataset/$mode"
 mkdir -p "$dir"
 ./runmodel.sh --dataset "$dataset" --folds 10 --runs 1 --seed 1 --generations 200 --chromosomes 500 --length 200 --mode standard --fitness class --mutation-method standard --mutation-rate 0.05 --local none --crossover standard --smote no --rule-mode "$mode" --results-dir "$dir" > "$dir/experiment.log" 2>&1
 echo "Completed $dataset $mode"
done
