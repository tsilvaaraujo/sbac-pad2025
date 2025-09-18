#!/bin/bash

MODEL_NAME="MobileNet"
INTERVAL=0.05

: "${NUM_THREADS:?NUM_THREADS is not set}"
: "${EXEC_ID:?EXEC_ID is not set}"

if (( NUM_THREADS == 144 )); then
  BATCH_SIZE=1152
elif (( NUM_THREADS == 72 )); then
  BATCH_SIZE=576
elif (( NUM_THREADS == 36 )); then
  BATCH_SIZE=288
elif (( NUM_THREADS == 18 )); then
  BATCH_SIZE=144
else
  BATCH_SIZE=72
fi

WORKER_DIR="/ssd/tsaraujo/saude/hcpa"
RESULTS_DIR="${WORKER_DIR}/results"
SINGULARITY_IMAGE="singularity.sif"
SINGULARITY_PATH="${WORKER_DIR}/${SINGULARITY_IMAGE}"
PYTHON_SCRIPT="diabetic_retinopathy.py"
MODEL_DIR="/home/users/tsaraujo/sbac-pad/experiment_4/${NUM_THREADS}"
EXEC_DIR="${MODEL_DIR}/${EXEC_ID}"

mkdir -p "$RESULTS_DIR" "$EXEC_DIR"
rm -rf "$RESULTS_DIR"/*

POWER_LOG_FILE="${RESULTS_DIR}/power_readings_${EXEC_ID}.csv"
MEMORY_LOG_FILE="${RESULTS_DIR}/memory_usage_${EXEC_ID}.csv"
SYS_MEMORY_LOG_FILE="${RESULTS_DIR}/system_memory_usage_${EXEC_ID}.csv"
CPU_USAGE_LOG_FILE="${RESULTS_DIR}/cpu_usage_${EXEC_ID}.csv"
VMSTAT_LOG_FILE="${RESULTS_DIR}/vmstat_log_${EXEC_ID}.csv"
CPU_CORE_LOG_FILE="${RESULTS_DIR}/cpu_per_core_${EXEC_ID}.csv"

POWER_FILES=(
  "/sys/class/hwmon/hwmon3/device/power1_average"
  "/sys/class/hwmon/hwmon4/device/power1_average"
  "/sys/class/hwmon/hwmon5/device/power1_average"
  "/sys/class/hwmon/hwmon6/device/power1_average"
  "/sys/class/hwmon/hwmon7/device/power1_average"
  "/sys/class/hwmon/hwmon8/device/power1_average"
)

echo "timestamp,grace_power_socket_0,cpu_power_socket_0,sysio_power_socket_0,grace_power_socket_1,cpu_power_socket_1,sysio_power_socket_1,total_power" > "$POWER_LOG_FILE"
echo "timestamp,rss_kb" > "$MEMORY_LOG_FILE"
echo "timestamp,system_used_kb" > "$SYS_MEMORY_LOG_FILE"
echo "timestamp,cpu_user,cpu_system,cpu_idle" > "$CPU_USAGE_LOG_FILE"
echo "timestamp,cs,pgfault,swap_in,swap_out" > "$VMSTAT_LOG_FILE"
echo "timestamp,cpu,usage_percent" > "$CPU_CORE_LOG_FILE"

collect_power() {
  while true; do
    timestamp=$(date +%s%3N)
    readings=()
    for file in "${POWER_FILES[@]}"; do
      value=$(cat "$file")
      readings+=("$value")
    done
    total_power=$((readings[0] + readings[3]))
    echo "$timestamp,${readings[*]},$total_power" | tr ' ' ',' >> "$POWER_LOG_FILE"
    sleep $INTERVAL
  done
}

monitor_memory() {
  while true; do
    pid=$(pgrep -f "$PYTHON_SCRIPT")
    if [ -n "$pid" ]; then
      rss=$(grep VmRSS /proc/$pid/status | awk '{print $2}')
      timestamp=$(date +%s%3N)
      echo "$timestamp,$rss" >> "$MEMORY_LOG_FILE"
    fi
    sleep $INTERVAL
  done
}

monitor_system_memory() {
  while true; do
    timestamp=$(date +%s%3N)
    used=$(free -k | awk '/Mem:/ {print $3}')
    echo "$timestamp,$used" >> "$SYS_MEMORY_LOG_FILE"
    sleep $INTERVAL
  done
}

monitor_cpu_usage() {
  while true; do
    timestamp=$(date +%s%3N)
    cpu=($(grep '^cpu ' /proc/stat))
    user=${cpu[1]}
    system=${cpu[3]}
    idle=${cpu[4]}
    echo "$timestamp,$user,$system,$idle" >> "$CPU_USAGE_LOG_FILE"
    sleep $INTERVAL
  done
}

monitor_vmstat() {
  while true; do
    timestamp=$(date +%s%3N)
    row=$(vmstat 1 2 | tail -1)
    cs=$(echo $row | awk '{print $12}')
    pf=$(echo $row | awk '{print $10}')
    si=$(echo $row | awk '{print $6}')
    so=$(echo $row | awk '{print $7}')
    echo "$timestamp,$cs,$pf,$si,$so" >> "$VMSTAT_LOG_FILE"
    sleep $INTERVAL
  done
}

monitor_cpu_per_core() {
  while true; do
    timestamp=$(date +%s%3N)
    for ((i = 0; i < NUM_THREADS; i++)); do
      line1=$(grep "^cpu$i " /proc/stat)
      sleep $INTERVAL
      line2=$(grep "^cpu$i " /proc/stat)

      fields1=($line1)
      fields2=($line2)

      total_diff=0
      active_diff=0

      for j in {1..10}; do
        delta=$((fields2[j] - fields1[j]))
        total_diff=$((total_diff + delta))
        if (( j != 4 && j != 5 )); then
          active_diff=$((active_diff + delta))
        fi
      done

      if (( total_diff > 0 )); then
        usage=$(awk -v a="$active_diff" -v t="$total_diff" 'BEGIN { printf "%.2f", 100*a/t }')
        echo "$timestamp,cpu$i,$usage" >> "$CPU_CORE_LOG_FILE"
      fi
    done
  done
}

cleanup() {
  echo "Stopping monitors..."
  kill $collector_pid $memory_pid $sysmem_pid $cpu_pid $vmstat_pid $core_pid 2>/dev/null
}
trap cleanup EXIT

collect_power & collector_pid=$!
monitor_memory & memory_pid=$!
monitor_system_memory & sysmem_pid=$!
monitor_cpu_usage & cpu_pid=$!
monitor_vmstat & vmstat_pid=$!
monitor_cpu_per_core & core_pid=$!

cd "$WORKER_DIR"
echo "🚀 Training MobileNet | Threads: $NUM_THREADS | Batch size: $BATCH_SIZE | ID: $EXEC_ID"

if (( NUM_THREADS == 144 )); then
  numactl --physcpubind=0-$((NUM_THREADS - 1)) --membind=0,1 \
  singularity exec --fakeroot "$SINGULARITY_PATH" \
    python3 "$PYTHON_SCRIPT" \
      --tfrec_dir data/unifesp \
      --dataset unifesp \
      --results results \
      --epochs 200 \
      --batch_size "$BATCH_SIZE" \
      --exec "$EXEC_ID" \
      --verbose 0 \
      --model "$MODEL_NAME"
else
  numactl --physcpubind=0-$((NUM_THREADS - 1)) --membind=0 \
  singularity exec --fakeroot "$SINGULARITY_PATH" \
    python3 "$PYTHON_SCRIPT" \
      --tfrec_dir data/unifesp \
      --dataset unifesp \
      --results results \
      --epochs 200 \
      --batch_size "$BATCH_SIZE" \
      --exec "$EXEC_ID" \
      --verbose 0 \
      --model "$MODEL_NAME"
fi
cp -r results/* "$EXEC_DIR"
