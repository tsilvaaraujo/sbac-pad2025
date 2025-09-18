#!/bin/bash
#SBATCH --job-name=dr_experiment_4
#SBATCH --output=logs/%x_%j.log
#SBATCH --error=logs/%x_%j.err
#SBATCH --exclusive
#SBATCH --time=24:00:00
#SBATCH --partition=grace
#SBATCH --nodelist=grace1

line=$(sed -n "$((SLURM_ARRAY_TASK_ID + 1))p" job_list.txt)
NUM_THREADS=$(echo "$line" | awk '{print $1}')
EXEC_ID=$(echo "$line" | awk '{print $2}')

echo "🚀 Running MobileNet | Threads: $NUM_THREADS | Exec ID: $EXEC_ID"

srun --export=NUM_THREADS="$NUM_THREADS",EXEC_ID="$EXEC_ID" ./run_scalability.sh
