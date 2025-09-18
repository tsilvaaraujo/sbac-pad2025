import pandas as pd
import os

def calculate_energy_for_run(algorithm_name, run_dir):
    try:
        run_id = os.path.basename(run_dir)
        interval_file = os.path.join(run_dir, f'{algorithm_name}-{run_id}.csv')
        power_file = os.path.join(run_dir, f'power_readings_{algorithm_name}_{run_id}.csv')

        interval_df = pd.read_csv(interval_file)
        power_df = pd.read_csv(power_file)

        initial_time = interval_df['initial_timestamp'].iloc[0]
        end_time = interval_df['final_timestamp'].iloc[-1]
        time_elapsed_seconds = interval_df['time_elapsed'].sum()

        filtered_df = power_df[
            (power_df['timestamp'] >= initial_time) &
            (power_df['timestamp'] <= end_time)
        ]

        mean_power_mw = filtered_df['total_power'].mean()
        mean_power_w = mean_power_mw / 1_000_000
        energy_j = mean_power_w * time_elapsed_seconds
        auc = interval_df['val_AUC'].iloc[-1]

        return energy_j / 1000, auc, time_elapsed_seconds
    except Exception as e:
        raise RuntimeError(f"Run failed in {run_dir}: {e}")

def process_algorithm(algorithm_name, algorithm_dir):
    run_metrics = []

    for run_name in os.listdir(algorithm_dir):
        run_dir = os.path.join(algorithm_dir, run_name)
        if os.path.isdir(run_dir):
            try:
                energy_kj, auc, time_elapsed = calculate_energy_for_run(algorithm_name, run_dir)
                run_metrics.append({
                    'energy_kj': energy_kj,
                    'auc': auc,
                    'time_elapsed': time_elapsed
                })
            except Exception as e:
                print(f'[WARN] Skipping {algorithm_name}/{run_name}: {e}')

    if not run_metrics:
        raise RuntimeError(f"No valid runs found for {algorithm_name}")

    df = pd.DataFrame(run_metrics)

    return {
        'Algorithm': algorithm_name,
        'Mean Energy (kJ)': df['energy_kj'].mean(),
        'Std Energy (kJ)': df['energy_kj'].std(),
        'Mean AUC': df['auc'].mean(),
        'Std AUC': df['auc'].std(),
        'Mean Time (s)': df['time_elapsed'].mean(),
        'Std Time (s)': df['time_elapsed'].std()
    }

def traverse_directories(root_dir):
    results = []

    for algorithm_name in sorted(os.listdir(root_dir)):
        algorithm_path = os.path.join(root_dir, algorithm_name)
        if os.path.isdir(algorithm_path):
            try:
                result = process_algorithm(algorithm_name, algorithm_path)
                results.append(result)
                print(f"[OK] {algorithm_name} processed.")
            except Exception as e:
                print(f"[ERROR] {algorithm_name}: {e}")

    if results:
        results_df = pd.DataFrame(results)
        output_file = os.path.join(root_dir, 'results.csv')
        results_df.to_csv(output_file, index=False)
        print(f"\n✅ Results saved to: {output_file}")
    else:
        print("\n⚠️ No results to write.")

if __name__ == "__main__":
    root_dir = './'
    traverse_directories(root_dir)
