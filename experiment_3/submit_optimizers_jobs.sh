#!/bin/bash

optimizers=(Adam AdamW Adadelta Adagrad Adamax Frtl Lion Nadam RMSprop SGD)
job_file="job_list_optimizer.txt"
rm -f "$job_file"

for opt in "${optimizers[@]}"; do
  for exec_id in {1..10}; do
    echo "$opt $exec_id" >> "$job_file"
  done
done

total_jobs=$(wc -l < "$job_file")
echo "📄 Generated $total_jobs jobs in $job_file"
sbatch --array=0-$((total_jobs - 1))%2 run_optimizers_array.sh
