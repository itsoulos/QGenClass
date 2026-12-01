DATASET=$1

nohup ./runmodel.sh \
  --dataset "$DATASET" \
  --folds 10 \
  --runs 10 \
  --generations 2000 \
  --chromosomes 500 \
  --mode standard \
  --fitness class \
  --mutation-method standard \
  --normalization zscore \
  --smote no \
  --results-dir "ZSCORE_RESULTS/${DATASET}" \
  > "${DATASET}_zscore_nohup.log" 2>&1 < /dev/null &
