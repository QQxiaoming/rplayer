#!/bin/sh
set -eu

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 INPUT_DIR OUTPUT_DIR [ICON] [TITLE] [INFO] [PREFIX]" >&2
    exit 2
fi

input_dir=$1
output_dir=$2
icon=${3:-}
title=${4:-}
info=${5:-}
prefix=${6:-}

if [ ! -d "$input_dir" ]; then
    echo "Input directory does not exist: $input_dir" >&2
    exit 2
fi
if ! mkdir -p "$output_dir"; then
    echo "Could not create output directory: $output_dir" >&2
    exit 1
fi

script_dir=$(CDPATH= cd "$(dirname "$0")" && pwd)
input_name=$(basename "$input_dir")
temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/rplayer-json.XXXXXX")
cleanup() {
    rm -rf "$temp_dir"
}
trap cleanup 0
trap 'exit 1' HUP INT TERM

for filename in "$input_dir"/*; do
    [ -d "$filename" ] || continue
    python3 "$script_dir/generate_image_data_json.py" \
        --dataDir "$filename" \
        --output "$temp_dir/$(basename "$filename").json" \
        --icon "$icon" --title "$title" --info "$info"
done

python3 "$script_dir/generate_video_data_json.py" \
    --dataDir "$input_dir" \
    --output "$temp_dir/video.json" \
    --icon "$icon" --title "$title" --info "$info"

python3 "$script_dir/merge_data_json.py" \
    --dataDir "$temp_dir" \
    --output "$output_dir/${prefix}${input_name}.json"
