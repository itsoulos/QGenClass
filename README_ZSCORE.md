# Optional Z-score normalization
Copy the patch into the QGenClass root and rebuild with qmake and make.
`--normalization=zscore` (binary) or `--normalization zscore` (runmodel.sh).
Default none preserves the old pipeline. Statistics use population standard deviation (N denominator), fitted only on training, after adaptive holdout split, before feature construction. Constant columns use scale 1. Labels unchanged. When SMOTE is enabled with zscore, it is applied after scaling and holdout splitting, only on training. Logs contain full-precision means and scales. Use distinct results directories for each setting.
The current main.cpp does not call the existing C/Python export functions; this patch does not activate or modify those exporters. To deploy rules, apply the logged transform before the rules (and feature construction if used).
