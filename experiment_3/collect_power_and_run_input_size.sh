#!/bin/bash

INTERVAL=0.05
WORKER_DIR="/ssd/tsaraujo/saude/hcpa"
RESULTS_DIR="/ssd/tsaraujo/saude/hcpa/results"
POWER_LOG_FILE="${RESULTS_DIR}/power_readings_${IMG_SIZE}_${EXEC_ID}.csv"
SINGULARITY_IMAGE="singularity.sif"
SINGULARITY_PATH="/ssd/tsaraujo/saude/hcpa/${SINGULARITY_IMAGE}"
PYTHON_SCRIPT="diabetic_retinopathy.py"
MODEL_DIR="/home/users/tsaraujo/sbac-pad/experiment_3/${IMG_SIZE}"
EXEC_DIR="$MODEL_DIR/${EXEC_ID}"

POWER_FILES=(
  "/sys/class/hwmon/hwmon3/device/power1_average"
  "/sys/class/hwmon/hwmon4/device/power1_average"
  "/sys/class/hwmon/hwmon5/device/power1_average"
  "/sys/class/hwmon/hwmon6/device/power1_average"
  "/sys/class/hwmon/hwmon7/device/power1_average"
  "/sys/class/hwmon/hwmon8/device/power1_average"
)

mkdir -p "$RESULTS_DIR"
mkdir -p "$EXEC_DIR"

rm -rf "$RESULTS_DIR"/*

for file in "${POWER_FILES[@]}"; do
  if [ ! -f "$file" ]; then
    echo "Error: Power file $file not found."
    exit 1
  fi
done

if [ ! -f "$SINGULARITY_PATH" ]; then
  echo "Error: Singularity image not found at $SINGULARITY_PATH"
  exit 1
fi

echo "timestamp,grace_power_socket_0,cpu_power_socket_0,sysio_power_socket_0,grace_power_socket_1,cpu_power_socket_1,sysio_power_socket_1,total_power" > "$POWER_LOG_FILE"

collect_power() {
  while true; do
    timestamp=$(date +%s%3N)
    readings=()
    total_power=0
    for file in "${POWER_FILES[@]}"; do
      value=$(cat "$file")
      readings+=("$value")
    done
    total_power=$((readings[0] + readings[3]))
    echo "$timestamp,${readings[*]},$total_power" | tr ' ' ',' >> "$POWER_LOG_FILE"
    sleep $INTERVAL
  done
}

cleanup() {
  echo "Stopping power collection..."
  kill $collector_pid 2>/dev/null
}
trap cleanup EXIT

collect_power &
collector_pid=$!

cd "$WORKER_DIR"
singularity exec --fakeroot "$SINGULARITY_IMAGE" \
  python3 "$PYTHON_SCRIPT" \
    --tfrec_dir data/"$IMG_SIZE" \
    --dataset "$IMG_SIZE" \
    --img_sizes "$IMG_SIZE" \
    --results results \
    --epochs 200 \
    --batch_size 288 \
    --exec "$EXEC_ID" \
    --verbose 0 \
    --model MobileNet

sleep 30
cp -r results/* "$EXEC_DIR"
