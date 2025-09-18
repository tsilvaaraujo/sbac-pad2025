#!/bin/bash

results_dir="."
output_csv="model_sizes.csv"

echo "Algorithm,Model Size (MB)" > "$output_csv"

for algorithm_dir in "$results_dir"/*; do
    if [ -d "$algorithm_dir" ]; then
        model_file="$algorithm_dir/1/unifesp-1.keras"

        if [ -f "$model_file" ]; then
            file_size_bytes=$(stat -c%s "$model_file")

            model_size_mb=$((file_size_bytes / 1000000))

            algorithm_name=$(basename "$algorithm_dir")

            echo "$algorithm_name,$model_size_mb" >> "$output_csv"
        else
            echo "Warning: Model file not found in $algorithm_dir" >&2
        fi
    fi
done
