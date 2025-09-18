#!/bin/bash
#SBATCH --job-name=dr_experiment_3
#SBATCH --output=logs/%x_%j.log
#SBATCH --error=logs/%x_%j.err
#SBATCH --exclusive
#SBATCH --time=24:00:00
#SBATCH --partition=grace
#SBATCH --nodelist=grace2

line=$(sed -n "$((SLURM_ARRAY_TASK_ID + 1))p" job_list_activation.txt)
activation=$(echo "$line" | awk '{print $1}')
exec_id=$(echo "$line" | awk '{print $2}')

echo "🚀 Running activation: $activation | Execution ID: $exec_id"

srun --export=ACTIVATION="$activation",EXEC_ID="$exec_id" ./run_activation_functions.sh
