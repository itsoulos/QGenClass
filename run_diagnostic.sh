#!/bin/bash
set -euo pipefail
[[ $# -ge 1 ]] || { echo "Usage: $0 dataset [runmodel options]"; exit 2; }
dataset=$1; shift
for length in 200 500 1000 2000; do
  dir="results_diagnostic/${dataset}/L${length}"
  mkdir -p "$dir"
  ./runmodel.sh --dataset "$dataset" --folds 10 --runs 1 --seed 1 \
    --generations 200 --chromosomes 500 --length "$length" \
    --mode standard --fitness class --mutation-method standard \
    --mutation-rate 0.05 --local none --crossover standard --smote no \
    --results-dir "$dir" "$@" > "$dir/experiment.log" 2>&1
  echo "Completed $dataset length=$length"
done
