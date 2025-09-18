# Running Experiment 2

To execute all jobs for Experiment 2, follow these steps:

1. **Navigate to the experiment directory:**
   ```sh
   cd experiment_2
   ```

2. **Submit all jobs using the provided script:**
   ```sh
   bash submit_all_jobs.sh
   ```

   This script will:
   - Generate a `job_list.txt` file containing all model and execution ID combinations.
   - Submit the jobs to SLURM as an array, with only 2 jobs in the queue.

3. **What happens next:**
   - The SLURM scheduler will pick up jobs from `job_list.txt` and execute them using the array mechanism defined in `run_models_array.sh`.
   - Each job will run with its respective model and execution ID.

4. **Extract results after jobs finish:**
   - Once all SLURM jobs have completed, you can extract and summarize the results by running:
     ```sh
     python extract_results.py
     ```
   - This script will process the outputs and generate the final results for your experiment.

**Note:** You do not need to manually create or edit `job_list.txt`; it is automatically generated