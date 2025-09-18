#!/bin/bash

activations=(elu exponential gelu hard_sigmoid linear mish relu selu sigmoid softmax softplus softsign tanh)
job_file="job_list_activation.txt"
rm -f "$job_file"

for act in "${activations[@]}"; do
  for exec_id in {1..10}; do
    echo "$act $exec_id" >> "$job_file"
  done
done

total_jobs=$(wc -l < "$job_file")
echo "📄 Generated $total_jobs jobs in $job_file"
sbatch --array=0-$((total_jobs - 1))%2 run_activation_functions_array.sh
