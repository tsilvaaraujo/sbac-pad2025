#!/bin/bash
#SBATCH --job-name=dr_experiment_2
#SBATCH --output=logs/%x_%j.log
#SBATCH --error=logs/%x_%j.err
#SBATCH --exclusive
#SBATCH --time=24:00:00
#SBATCH --partition=grace
#SBATCH --nodelist=grace2

line=$(sed -n "$((SLURM_ARRAY_TASK_ID + 1))p" job_list.txt)
model_name=$(echo "$line" | awk '{print $1}')
exec_id=$(echo "$line" | awk '{print $2}')

echo "🚀 Running model: $model_name | Execution ID: $exec_id"

srun --export=MODEL_NAME="$model_name",EXEC_ID="$exec_id" ./run_models.sh
