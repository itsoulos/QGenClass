#!/bin/bash

DATASET="${1:?Usage: ./monitor_ddfc2000.sh DATASET}"
RESULTS="results_ddfc2000"
LOG="logs_ddfc2000/${DATASET}.log"

METHODS=(baseline standard gini gini_continuous gini_hybrid)

while true
do
    clear

    echo "QGenClass - DDFC 2000"
    echo "Dataset: $DATASET"
    echo "Date: $(date '+%d/%m/%Y %H:%M:%S')"
    echo

    printf "%-17s %8s %18s %9s %9s %9s\n" \
        "Method" "Runs" "Error (%)" \
        "Precision" "Recall" "F1"

    printf '%s\n' "$(printf '=%.0s' {1..78})"

    TOTAL=0

    for METHOD in "${METHODS[@]}"
    do
        DIR="$RESULTS/$METHOD"

        FILE=$(find "$DIR" -type f \
            -name "${DATASET}_*summary*.tsv" \
            -printf '%T@ %p\n' 2>/dev/null |
            sort -nr | head -1 | cut -d' ' -f2-)

        if [[ -f "$FILE" ]]; then

            COUNT=$(awk -F '\t' \
                'NR>1 && NF>=9 {n++} END {print n+0}' \
                "$FILE")

            TOTAL=$((TOTAL + COUNT))

            awk -F '\t' -v method="$METHOD" '
                NR>1 && NF>=9 {
                    n++
                    e += $4
                    e2 += $4*$4
                    p += $6
                    r += $7
                    f += $8
                }
                END {
                    if(n>0) {
                        mean=e/n
                        var=(n>1)?(e2-e*e/n)/(n-1):0
                        if(var<0) var=0

                        printf "%-17s %4d/100 %8.2f +/- %5.2f %9.4f %9.4f %9.4f\n",
                            method,n,mean,sqrt(var),
                            p/n,r/n,f/n
                    } else {
                        printf "%-17s    0/100  Waiting...\n",
                            method
                    }
                }
            ' "$FILE"

        else
            printf "%-17s    0/100  Waiting...\n" "$METHOD"
        fi
    done

    echo
    printf "Total progress: %d/500 (%d%%)\n" \
        "$TOTAL" "$((TOTAL*100/500))"

    echo
    echo "===== CURRENT RUN ====="

    pgrep -af QGenClass | awk -v ds="$DATASET" '
        /--train_file=/ && index($0,ds "_") {
            fold="?"
            seed="?"
            method="?"
            mode="?"
            gens="?"

            for(i=1;i<=NF;i++) {
                if($i ~ /--train_file=/) {
                    fold=$i
                    sub(/^.*_/,"",fold)
                    sub(/\..*$/,"",fold)
                }

                if($i ~ /^--random_seed=/) {
                    seed=$i
                    sub(/^.*=/,"",seed)
                }

                if($i ~ /^--fc_method=/) {
                    method=$i
                    sub(/^.*=/,"",method)
                }

                if($i ~ /^--mode=/) {
                    mode=$i
                    sub(/^.*=/,"",mode)
                }

                if($i ~ /^--pop_gens=/) {
                    gens=$i
                    sub(/^.*=/,"",gens)
                }
            }

            if(mode=="standard") method="baseline"

            printf "PID: %s | Method: %s\n",$1,method
            printf "Fold: %s/10 | Seed: %s | Generations: %s\n",
                fold,seed,gens

            found=1
        }

        END {
            if(!found) print "No active run."
        }
    '

    echo
    echo "===== LATEST COMPLETED RUN ====="

    if [[ -f "$LOG" ]]; then
        grep 'CLASS_ERROR:.*F1SCORE:' "$LOG" | tail -1
    fi

    echo
    echo "Refreshing every 5 seconds. Ctrl+C to exit."

    sleep 5
done
