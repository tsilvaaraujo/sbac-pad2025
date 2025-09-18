import pandas as pd
import os

def parse_per_core_cpu(csv_path):
    try:
        df = pd.read_csv(csv_path)
        if df.empty or "cpu" not in df.columns or "usage_percent" not in df.columns:
            return None, None, None, None

        df = df.dropna(subset=["cpu", "usage_percent"])
        df = df[df["cpu"].str.match(r'^cpu\d+$')]

        if df.empty:
            return None, None, None, None

        per_core_avg = df.groupby("cpu")["usage_percent"].mean()

        return (
            per_core_avg.mean(),
            per_core_avg.std(),
            per_core_avg.max(),
            (per_core_avg > 1.0).sum()
        )

    except Exception as e:
        print(f"[WARN] Failed to parse per-core CPU file {csv_path}: {e}")
        return None, None, None, None


def calculate_metrics_for_run(model_name, run_dir):
    try:
        run_id = os.path.basename(run_dir)
        thread_count = os.path.basename(os.path.dirname(run_dir))

        interval_file = os.path.join(run_dir, f'{model_name}-{run_id}.csv')
        power_file = os.path.join(run_dir, f'power_readings_{run_id}.csv')
        memory_file = os.path.join(run_dir, f'memory_usage_{run_id}.csv')
        system_mem_file = os.path.join(run_dir, f'system_memory_usage_{run_id}.csv')
        cpu_file = os.path.join(run_dir, f'cpu_usage_{run_id}.csv')
        vmstat_file = os.path.join(run_dir, f'vmstat_log_{run_id}.csv')
        per_core_file = os.path.join(run_dir, f'cpu_per_core_{run_id}.csv')

        interval_df = pd.read_csv(interval_file)
        initial_time = interval_df['initial_timestamp'].iloc[0]
        end_time = interval_df['final_timestamp'].iloc[-1]
        time_elapsed_seconds = interval_df['time_elapsed'].sum()
        auc = interval_df['val_AUC'].iloc[-1]

        power_df = pd.read_csv(power_file)
        filtered_power = power_df[
            (power_df['timestamp'] >= initial_time) &
            (power_df['timestamp'] <= end_time)
        ]
        mean_power_mw = filtered_power['total_power'].mean()
        energy_j = (mean_power_mw / 1_000_000) * time_elapsed_seconds

        max_rss_kb = pd.read_csv(memory_file)['rss_kb'].max() if os.path.exists(memory_file) else None
        mean_sys_mem_kb = pd.read_csv(system_mem_file)['system_used_kb'].mean() if os.path.exists(system_mem_file) else None

        if os.path.exists(cpu_file):
            cpu_df = pd.read_csv(cpu_file)
            delta_user = cpu_df['cpu_user'].diff().mean()
            delta_sys = cpu_df['cpu_system'].diff().mean()
            delta_idle = cpu_df['cpu_idle'].diff().mean()
            cpu_usage_pct = 100 * (delta_user + delta_sys) / max((delta_user + delta_sys + delta_idle), 1)
        else:
            cpu_usage_pct = None

        if os.path.exists(vmstat_file):
            vm_df = pd.read_csv(vmstat_file)
            mean_cs = vm_df['cs'].mean()
            mean_pf = vm_df['pgfault'].mean()
        else:
            mean_cs = mean_pf = None

        mean_core_usage, std_core_usage, peak_core_usage, active_core_count = parse_per_core_cpu(per_core_file)

        return {
            'Threads': int(thread_count),
            'Run ID': int(run_id),
            'Energy (kJ)': energy_j / 1000,
            'AUC': auc,
            'Time (s)': time_elapsed_seconds,
            'Max RSS (MB)': max_rss_kb / 1024 if max_rss_kb else None,
            'Mean System Mem (MB)': mean_sys_mem_kb / 1024 if mean_sys_mem_kb else None,
            'Global CPU Usage (%)': cpu_usage_pct,
            'Context Switches': mean_cs,
            'Page Faults': mean_pf,
            'Per-Core Mean (%)': mean_core_usage,
            'Per-Core Std (%)': std_core_usage,
            'Per-Core Peak (%)': peak_core_usage,
            'Active Core Count': active_core_count
        }

    except Exception as e:
        raise RuntimeError(f"Run failed in {run_dir}: {e}")


def process_thread_group(model_name, thread_dir):
    run_metrics = []

    for run_id in sorted(os.listdir(thread_dir)):
        run_path = os.path.join(thread_dir, run_id)
        if os.path.isdir(run_path):
            try:
                result = calculate_metrics_for_run(model_name, run_path)
                run_metrics.append(result)
            except Exception as e:
                print(f'[WARN] Skipping {thread_dir}/{run_id}: {e}')

    if not run_metrics:
        raise RuntimeError(f"No valid runs in {thread_dir}")

    return pd.DataFrame(run_metrics)


def traverse_experiment(root_dir, model_name="MobileNet"):
    all_dfs = []
    summary_rows = []

    for thread_name in sorted(os.listdir(root_dir)):
        thread_dir = os.path.join(root_dir, thread_name)
        if os.path.isdir(thread_dir):
            try:
                df = process_thread_group(model_name, thread_dir)
                all_dfs.append(df)

                summary = {
                    'Threads': int(thread_name),
                    'Mean Energy (kJ)': df['Energy (kJ)'].mean(),
                    'Std Energy (kJ)': df['Energy (kJ)'].std(),
                    'Mean AUC': df['AUC'].mean(),
                    'Std AUC': df['AUC'].std(),
                    'Mean Time (s)': df['Time (s)'].mean(),
                    'Std Time (s)': df['Time (s)'].std()
                }
                summary_rows.append(summary)

                print(f"[OK] Processed thread group: {thread_name}")
            except Exception as e:
                print(f"[ERROR] Skipping {thread_name}: {e}")

    if all_dfs:
        full_df = pd.concat(all_dfs, ignore_index=True)
        full_df.to_csv(os.path.join(root_dir, 'results_detailed.csv'), index=False)

        summary_df = pd.DataFrame(summary_rows)
        summary_df.to_csv(os.path.join(root_dir, 'results_summary.csv'), index=False)

        print(f"\n✅ Results saved to:\n  • results_detailed.csv\n  • results_summary.csv")
    else:
        print("\n⚠️ No results written. Please check experiment directory structure.")


if __name__ == "__main__":
    root_dir = './'
    traverse_experiment(root_dir)
