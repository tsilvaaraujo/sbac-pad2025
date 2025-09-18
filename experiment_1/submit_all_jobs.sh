#!/bin/bash

models=(
  Xception VGG16 VGG19 ResNet50 ResNet50V2 ResNet101 ResNet101V2 ResNet152 ResNet152V2
  InceptionV3 InceptionResNetV2 MobileNet MobileNetV2 DenseNet121 DenseNet169 DenseNet201
  NASNetMobile NASNetLarge EfficientNetB0 EfficientNetB1 EfficientNetB2 EfficientNetB3
  EfficientNetB4 EfficientNetB5 EfficientNetB6 EfficientNetB7 EfficientNetV2B0 EfficientNetV2B1
  EfficientNetV2B2 EfficientNetV2B3 EfficientNetV2S EfficientNetV2M EfficientNetV2L
  ConvNeXtBase ConvNeXtLarge ConvNeXtSmall ConvNeXtTiny ConvNeXtXLarge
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
