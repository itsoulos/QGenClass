#!/usr/bin/env bash
set -uo pipefail

usage() {
  cat <<'HELP'
Usage: ./runmodel.sh --dataset NAME [options]
       ./runmodel.sh --train FILE --test FILE [options]

General:
  --exe PATH                  Executable (default ./QGenClass)
  --data-dir DIR              Directory containing NAME.train / NAME.test
  --dataset NAME              Dataset name
  --train FILE                Training file
  --test FILE                 Test file
  --folds N                   Number of folds: 1 or 10 (default 1)
  --runs N                    Number of runs per fold (default 1)
  --seed N                    First random seed (default 1)
  --results-dir DIR           Logs directory (default results)
  --summary-file FILE         Per-run metrics TSV (default results/summary_*.tsv)
  --help                      Show this help

QGenClass parameters:
  --mode                       default standard  (QGenClass: --mode)
  --fc-method                  standard|gini|gini_continuous|gini_hybrid (default standard)
  --fc-thresholds              thresholds per variable (default 5)
  --features                   default 5  (QGenClass: --features)
  --train-format               default data  (QGenClass: --train_format)
  --test-format                default data  (QGenClass: --test_format)
  --chromosomes                default 500  (QGenClass: --pop_count)
  --rule-mode                  sequential|competitive|competitive_f1|full_competitive|full_competitive_f1
  --length                     default 200  (QGenClass: --pop_size)
  --generations                default 2000  (QGenClass: --pop_gens)
  --selection-rate             default 0.1  (QGenClass: --pop_srate)
  --mutation-rate              default 0.05  (QGenClass: --pop_mrate)
  --mutation-method            default standard (standard|active|targeted|active_equal|targeted_equal|gradient|adam|semantic_adam|entropy|differential)
  --differential-f            default 0.5 (range 0..2)
  --differential-fraction     default 0.5 (range 0..1)
  --entropy-gamma              default 1.0 (range 0..3)
  --local                      default targeted  (QGenClass: --pop_lmethod)
  --fbeta-beta                 default 2.0 (minority F-beta; higher favors recall)
  --fpr-limit                  default 0.10 (majority false-positive rate threshold)
  --fpr-penalty                default 5.0 (soft penalty strength)
  --sampling-interval          default 20 (resample every K generations)
  --sampling-ratio             default 1 (majority/minority ratio)
  --sampling-lambda            default 0.75 (hybrid sampled-loss weight)
  --sampling-minority-n        default 0 (all minority examples)
  --macropr-alpha              default 0.5 (macroPR recall weight)
  --adaptive-interval          default 20
  --adaptive-step              default 0.05
  --adaptive-validation        default 0.2
  --adaptive-hysteresis        default 0.02
  --fitness                    default class  (QGenClass: --pop_fitnessmethod)
  --termination                default maxiters  (QGenClass: --pop_termination)
  --crossitems                 default 10  (QGenClass: --pop_crossitems)
  --localitems                 default 20  (QGenClass: --pop_localitems)
  --localgens                  default 50  (QGenClass: --pop_localgens)
  --class-percent              default 0.5  (QGenClass: --pop_classpercent)
  --average-percent            default 0.5  (QGenClass: --pop_averagepercent)
  --squared-percent            default 0.0  (QGenClass: --pop_squaredpercent)
  --targeted-iterations        default 50  (QGenClass: --targeted_iterations)
  --targeted-stagnation-limit  default 20  (QGenClass: --targeted_stagnationlimit)
  --targeted-burst-iterations  default 200  (QGenClass: --targeted_burstiterations)
  --crossover                  default targeted  (QGenClass: --cross_method)
  --targeted-cross-iterations  default 20  (QGenClass: --targeted_crossiterations)
  --targeted-cross-elite-fraction default 0.2  (QGenClass: --targeted_crosselitefraction)
  --targeted-cross-max-block   default 16  (QGenClass: --targeted_crossmaxblock)
  --smote                      default no  (QGenClass: --enable_smote)
  --smote-k                    default 5  (QGenClass: --smote_k)
  --smote-ratio                default 1.0 (target minority/majority ratio)
  --c-output                   default classifier.c  (QGenClass: --coutput_file)
  --python-output              default classifier.py  (QGenClass: --pythonoutput_file)

Aliases: --population for --chromosomes; --local-method for --local
         --fitness-method for --fitness; --cross-method for --crossover
         --feature-construction is shorthand for --mode feature_construction
HELP
}

exe=./QGenClass
data_dir="$HOME/Desktop/ERGASIES/FeatureConstruction2/datasets/tenfolding"
dataset=; train=; test=; folds=1; runs=1; seed=1; results_dir=results; summary_file=
declare -A config=()
config[mode]='standard'
config[rule_mode]='sequential'
config[features]='5'
config[fc_method]='standard'
config[fc_thresholds]='5'
config[train_format]='data'
config[test_format]='data'
config[pop_count]='500'
config[pop_size]='200'
config[pop_gens]='2000'
config[pop_srate]='0.1'
config[pop_mrate]='0.05'
config[pop_mutationmethod]='standard'
config[guided_steps]='2'
config[guided_codons]='4'
config[guided_budget]='16'
config[guided_alpha]='1.0'
config[guided_fraction]='0.05'
config[entropy_gamma]='1.0'
config[differential_f]='0.5'
config[differential_fraction]='0.5'
config[pop_lmethod]='targeted'
config[pop_fitnessmethod]='class'
config[pop_macropr_alpha]='0.5'
config[sampling_interval]='20'
config[sampling_ratio]='1'
config[sampling_lambda]='0.75'
config[fbeta_beta]='2.0'
config[fpr_limit]='0.10'
config[fpr_penalty]='5.0'
config[sampling_minority_n]='0'
config[adaptive_interval]='20'
config[adaptive_step]='0.05'
config[adaptive_validation]='0.2'
config[pop_termination]='maxiters'
config[pop_crossitems]='10'
config[pop_localitems]='20'
config[pop_localgens]='50'
config[pop_classpercent]='0.5'
config[pop_averagepercent]='0.5'
config[pop_squaredpercent]='0.0'
config[targeted_iterations]='50'
config[targeted_stagnationlimit]='20'
config[targeted_burstiterations]='200'
config[cross_method]='targeted'
config[targeted_crossiterations]='20'
config[targeted_crosselitefraction]='0.2'
config[targeted_crossmaxblock]='16'
config[enable_smote]='no'
config[smote_k]='5'
config[smote_ratio]='1.0'
config[coutput_file]='classifier.c'
config[pythonoutput_file]='classifier.py'

declare -A options=()
options[mode]=mode
options[rule-mode]=rule_mode
options[rule_mode]=rule_mode
options[features]=features
options[fc-method]=fc_method
options[fc-thresholds]=fc_thresholds
options[train-format]=train_format
options[test-format]=test_format
options[chromosomes]=pop_count
options[length]=pop_size
options[generations]=pop_gens
options[selection-rate]=pop_srate
options[mutation-rate]=pop_mrate
options[guided-steps]=guided_steps
options[guided-codons]=guided_codons
options[guided-budget]=guided_budget
options[guided-alpha]=guided_alpha
options[guided-fraction]=guided_fraction
options[differential-f]=differential_f
options[differential-fraction]=differential_fraction
options[differential_f]=differential_f
options[differential_fraction]=differential_fraction
options[entropy-gamma]=entropy_gamma
options[entropy_gamma]=entropy_gamma
options[mutation-method]=pop_mutationmethod
options[pop_mutationmethod]=pop_mutationmethod
options[local]=pop_lmethod
options[fitness]=pop_fitnessmethod
options[macropr-alpha]=pop_macropr_alpha
options[sampling-interval]=sampling_interval
options[sampling-ratio]=sampling_ratio
options[sampling-lambda]=sampling_lambda
options[fbeta-beta]=fbeta_beta
options[fpr-limit]=fpr_limit
options[fpr-penalty]=fpr_penalty
options[sampling-minority-n]=sampling_minority_n
options[adaptive-interval]=adaptive_interval
options[adaptive-step]=adaptive_step
options[adaptive-validation]=adaptive_validation
options[adaptive-hysteresis]=adaptive_hysteresis
options[termination]=pop_termination
options[crossitems]=pop_crossitems
options[localitems]=pop_localitems
options[localgens]=pop_localgens
options[class-percent]=pop_classpercent
options[average-percent]=pop_averagepercent
options[squared-percent]=pop_squaredpercent
options[targeted-iterations]=targeted_iterations
options[targeted-stagnation-limit]=targeted_stagnationlimit
options[targeted-burst-iterations]=targeted_burstiterations
options[crossover]=cross_method
options[targeted-cross-iterations]=targeted_crossiterations
options[targeted-cross-elite-fraction]=targeted_crosselitefraction
options[targeted-cross-max-block]=targeted_crossmaxblock
options[smote]=enable_smote
options[smote-k]=smote_k
options[smote-ratio]=smote_ratio
options[c-output]=coutput_file
options[python-output]=pythonoutput_file
options[population]=pop_count
options[local-method]=pop_lmethod
options[fitness-method]=pop_fitnessmethod
options[cross-method]=cross_method

while (($#)); do
  case "$1" in
    --help|-h) usage; exit 0 ;;
    --feature-construction) config[mode]=feature_construction; shift ;;
    --*)
      key=${1#--}
      if [[ "$key" == *=* ]]; then value=${key#*=}; key=${key%%=*}; shift
      else
        if (($# < 2)); then echo "Missing value for --$key" >&2; exit 2; fi
        value=$2; shift 2
      fi
      case "$key" in
        exe|data-dir|dataset|train|test|folds|runs|seed|results-dir|summary-file)
          case "$key" in
            exe) exe=$value ;; data-dir) data_dir=$value ;; dataset) dataset=$value ;;
            train) train=$value ;; test) test=$value ;; folds) folds=$value ;; runs) runs=$value ;;
            seed) seed=$value ;; results-dir) results_dir=$value ;;
            summary-file) summary_file=$value ;;
          esac ;;
        *) if [[ -v options[$key] ]]; then config[${options[$key]}]=$value
           else echo "Unknown option: --$key" >&2; usage >&2; exit 2; fi ;;
      esac ;;
    *) echo "Unexpected argument: $1" >&2; usage >&2; exit 2 ;;
  esac
done

for v in folds runs seed; do
  if [[ ! ${!v} =~ ^[0-9]+$ ]]; then echo "Invalid $v: ${!v}" >&2; exit 2; fi
done
(( folds == 1 || folds == 10 )) || { echo "--folds must be 1 or 10" >&2; exit 2; }
(( runs > 0 )) || { echo 'runs must be positive' >&2; exit 2; }
(( seed + runs - 1 <= 1000 )) || { echo 'QGenClass random_seed range is 0..1000' >&2; exit 2; }
case ${config[mode]} in standard|feature_construction) ;; *) echo 'Invalid mode' >&2; exit 2;; esac
case ${config[pop_mutationmethod]} in standard|active|targeted|active_equal|targeted_equal|gradient|adam|semantic_adam|entropy|differential) ;; *) echo 'Invalid mutation method' >&2; exit 2;; esac
case ${config[pop_lmethod]} in none|crossover|mutate|mutateWorst|siman|hill|de|gd|adam|targeted|targetedWorst|targetedBest|constants) ;; *) echo 'Invalid local search' >&2; exit 2;; esac
case ${config[pop_fitnessmethod]} in class|average|squared|mixed|mean|weightedF1|macroF1|macroPR|adaptive_mixed|adaptive_mixed_gmean|adaptive_mixed_minority_f1|minority_f1|minority_fbeta|constrained_recall|balanced_sampling|hybrid_sampling) ;; *) echo 'Invalid fitness' >&2; exit 2;; esac
if ! awk -v x="${config[sampling_lambda]}" 'BEGIN {exit !(x ~ /^([0-9]+([.][0-9]*)?|[.][0-9]+)$/ && x>=0 && x<=1)}'; then
  echo "sampling-lambda must be between 0 and 1" >&2; exit 2
fi
if ! awk -v x="${config[fbeta_beta]}" 'BEGIN {exit !(x ~ /^([0-9]+([.][0-9]*)?|[.][0-9]+)$/ && x>0 && x<=100)}'; then
  echo "fbeta-beta must be in (0,100]" >&2; exit 2
fi
if ! awk -v x="${config[fpr_limit]}" 'BEGIN {exit !(x ~ /^([0-9]+([.][0-9]*)?|[.][0-9]+)$/ && x>=0 && x<=1)}'; then
  echo "fpr-limit must be between 0 and 1" >&2; exit 2
fi
if ! awk -v x="${config[fpr_penalty]}" 'BEGIN {exit !(x ~ /^([0-9]+([.][0-9]*)?|[.][0-9]+)$/ && x>=0 && x<=1000)}'; then
  echo "fpr-penalty must be between 0 and 1000" >&2; exit 2
fi
case ${config[cross_method]} in standard|targeted|targetedWorst) ;; *) echo 'Invalid crossover' >&2; exit 2;; esac
case ${config[pop_termination]} in maxiters|doublebox|similarity) ;; *) echo 'Invalid termination' >&2; exit 2;; esac
case ${config[enable_smote]} in yes|no) ;; *) echo 'Invalid smote value' >&2; exit 2;; esac
if ! awk -v x="${config[smote_ratio]}" 'BEGIN {exit !(x ~ /^([0-9]+([.][0-9]*)?|[.][0-9]+)$/ && x>=0 && x<=1)}'; then
  echo 'smote-ratio must be between 0 and 1' >&2; exit 2
fi
for fmt in train_format test_format; do case ${config[$fmt]} in data|csv|arff) ;; *) echo "Invalid $fmt" >&2; exit 2;; esac; done
if [[ ! ${config[features]} =~ ^[0-9]+$ ]] || ((config[features] < 1 || config[features] > 100)); then
  echo 'features must be between 1 and 100' >&2; exit 2
fi
if (( folds == 10 )); then
  [[ -n $dataset && -z $train && -z $test ]] || { echo '--folds 10 requires --dataset only' >&2; exit 2; }
  for ((fold=1;fold<=10;fold++)); do
    for ext in train test; do
      file="$data_dir/${dataset}_${fold}.$ext"
      [[ -f $file ]] || { echo "Missing fold file: $file" >&2; exit 2; }
    done
  done
else
  if [[ -n $dataset ]]; then
    [[ -n $train ]] || train="$data_dir/$dataset.train"
    [[ -n $test ]] || test="$data_dir/$dataset.test"
  fi
  [[ -n $train && -n $test ]] || { echo 'Specify --dataset or --train and --test' >&2; exit 2; }
  for v in train test; do
    if [[ ! -f ${!v} && -f $data_dir/${!v} ]]; then printf -v "$v" '%s' "$data_dir/${!v}"; fi
    [[ -f ${!v} ]] || { echo "Missing $v file: ${!v}" >&2; exit 2; }
  done
fi
[[ -x $exe ]] || { echo "Missing executable: $exe" >&2; exit 2; }
mkdir -p -- "$results_dir" || exit 2
dataset_tag=${dataset:-$(basename "$train")}
dataset_tag=${dataset_tag//[^a-zA-Z0-9_.-]/_}
if [[ -z $summary_file ]]; then
  summary_file="$results_dir/${dataset_tag}_${config[pop_mutationmethod]}_${config[mode]}_${config[pop_fitnessmethod]}_summary_$(date +%Y%m%d_%H%M%S).tsv"
fi
mkdir -p -- "$(dirname "$summary_file")"
printf 'fold\trun\tseed\tclass_error_percent\taccuracy_percent\tprecision\trecall\tf1score\tlogfile\n' > "$summary_file"
# Sort keys to ensure reproducible argument order.
mapfile -t keys < <(printf '%s\n' "${!config[@]}" | LC_ALL=C sort)
for ((fold=1;fold<=folds;fold++)); do
  if (( folds == 10 )); then
    train="$data_dir/${dataset}_${fold}.train"
    test="$data_dir/${dataset}_${fold}.test"
  fi
for ((run=0;run<runs;run++)); do
  current_seed=$((seed+run))
  cmd=("$exe" "--train_file=$train" "--test_file=$test" "--random_seed=$current_seed")
  for key in "${keys[@]}"; do cmd+=("--$key=${config[$key]}"); done
  logfile="$results_dir/${dataset_tag}_${config[pop_mutationmethod]}_${config[mode]}_${config[pop_fitnessmethod]}_fold${fold}_seed${current_seed}_$(date +%Y%m%d_%H%M%S).log"
  printf 'Running (%d/%d): ' "$((run+1))" "$runs"; printf '%q ' "${cmd[@]}"; echo
  # Keep compact progress, final metrics, and confusion matrices only.
  "${cmd[@]}" 2>&1 | LC_ALL=C awk '
    /GENERATION[[:space:]]*=/ {
      if (match($0, /GENERATION[[:space:]]*=[[:space:]]*[0-9]+/)) {
        gen=substr($0,RSTART,RLENGTH); gsub(/[^0-9]/,"",gen)
        if (gen % 50 == 0) { print; fflush() }
      }
      next
    }
    /\*\* CONFUSION MATRIX \*\*/ { matrix=1; print; fflush(); next }
    matrix && /^[[:space:]]*[0-9]+([[:space:]]+[0-9]+)*[[:space:]]*$/ { print; fflush(); next }
    matrix { matrix=0 }
    /^DIAG_/ { print; fflush(); next }
    /CLASS_ERROR:.*PRECISION:.*RECALL:.*F1SCORE:/ { print; fflush(); next }
    /^(TEST REPORT=>|CLASS\[|QGenClass failed|Error:|ERROR:|Segmentation fault|Killed)/ { print; fflush(); next }
  ' | tee "$logfile"
  status=${PIPESTATUS[0]}
  if ((status != 0)); then echo "QGenClass failed (exit $status); log: $logfile" >&2; exit "$status"; fi
  metrics=$(LC_ALL=C awk '
    /CLASS_ERROR:/ {
      ce=pr=re=f1=""
      for(i=1;i<=NF;i++) {
        if($i=="CLASS_ERROR:") ce=$(i+1)
        else if($i=="PRECISION:") pr=$(i+1)
        else if($i=="RECALL:") re=$(i+1)
        else if($i=="F1SCORE:") f1=$(i+1)
      }
      if(ce!="" && pr!="" && re!="" && f1!="")
        result=ce " " pr " " re " " f1
    }
    END {print result}
  ' "$logfile")
  if grep -q "^DIAG_INVALID final_test" "$logfile"; then echo "Invalid final evaluation: $logfile" >&2; exit 1; fi
  if [[ -z $metrics ]]; then
    echo "Missing CLASS_ERROR/PRECISION/RECALL/F1SCORE in $logfile" >&2
    exit 1
  fi
  read -r class_error precision recall f1score <<< "$metrics"
  if ! LC_ALL=C awk -v e="$class_error" -v p="$precision" -v r="$recall" -v f="$f1score" 'BEGIN { n="^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)([eE][+-]?[0-9]+)?$"; exit !(e~n && p~n && r~n && f~n && e>=0 && e<=100 && p>=0 && p<=1 && r>=0 && r<=1 && f>=0 && f<=1) }'; then
    echo "Invalid metrics; preserved log: $logfile" >&2; exit 1
  fi
  accuracy=$(awk -v e="$class_error" 'BEGIN {printf "%.10f",100-e}')
  printf '%d\t%d\t%d\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$fold" "$((run+1))" "$current_seed" "$class_error" "$accuracy" \
    "$precision" "$recall" "$f1score" "$logfile" >> "$summary_file"
  echo "Log: $logfile"
done
done

echo
echo "Summary for $((folds*runs)) runs:"
LC_ALL=C awk -F '\t' '
NR==1 {next}
{
  n++
  for(i=4;i<=8;i++) {
    x=$i+0
    sum[i]+=x
    sq[i]+=x*x
  }
}
END {
  if(n==0) exit 1
  name[4]="Class error (%)"
  name[5]="Accuracy (%)"
  name[6]="Precision"
  name[7]="Recall"
  name[8]="F1 score"
  printf "%-19s %14s %14s\n","Metric","Mean","Std.Dev."
  for(i=4;i<=8;i++) {
    avg=sum[i]/n
    variance=n>1?(sq[i]-sum[i]*sum[i]/n)/(n-1):0
    if(variance<0) variance=0
    printf "%-19s %14.8f %14.8f\n",name[i],avg,sqrt(variance)
  }
}' "$summary_file"
echo "Per-run results: $summary_file"

