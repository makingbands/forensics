#!/usr/bin/env bash
set -euo pipefail

RAW_DIR="data/raw"
CHUNK_DIR="data/chunks"
mkdir -p "$CHUNK_DIR"

python3 scripts/clean_and_chunk.py "$RAW_DIR" "$CHUNK_DIR"
