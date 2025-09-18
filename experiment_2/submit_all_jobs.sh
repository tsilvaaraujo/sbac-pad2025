#!/bin/bash

models=(
  MobileNet MobileNetV2 NASNetMobile InceptionV3
  EfficientNetB0 EfficientNetB1  EfficientNetB2
  EfficientNetB3 EfficientNetV2B0 EfficientNetV2B1
  EfficientNetV2B2 EfficientNetV2B3
)

job_file="job_list.txt"
rm -f "$job_file"
for model_name in "${models[@]}"; do
  for exec_id in {1..10}; do
    echo "$model_name $exec_id" >> "$job_file"
  done
done

total_jobs=$(wc -l < "$job_file")
echo "📄 Generated $total_jobs jobs in $job_file"

sbatch --array=0-$((total_jobs - 1))%2 run_models_array.sh
