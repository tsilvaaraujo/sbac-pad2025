#!/bin/bash

threads=(144 72 36 18 9 1)
job_file="job_list.txt"
rm -f "$job_file"

for num_threads in "${threads[@]}"; do
  for exec_id in {1..10}; do
    echo "$num_threads $exec_id" >> "$job_file"
  done
done

total_jobs=$(wc -l < "$job_file")
echo "📄 Generated $total_jobs jobs in $job_file"

sbatch --array=0-$((total_jobs - 1))%2 run_scalability_array.sh
