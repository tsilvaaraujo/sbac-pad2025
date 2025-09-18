#!/bin/bash

img_sizes=(500 400 300 200 100)
job_file="job_list_input_size.txt"
rm -f "$job_file"

for size in "${img_sizes[@]}"; do
  for exec_id in {1..10}; do
    echo "$size $exec_id" >> "$job_file"
  done
done

total_jobs=$(wc -l < "$job_file")
echo "📄 Generated $total_jobs jobs in $job_file"
sbatch --array=0-$((total_jobs - 1))%2 run_input_size_array.sh
