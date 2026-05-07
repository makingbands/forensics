#!/usr/bin/env bash
set -euo pipefail

DATA_DIR="data/raw"
mkdir -p "$DATA_DIR"

echo "Place OCR text archives into $DATA_DIR and extract them manually:"
echo "  tar -xvf dataset.tar.gz -C $DATA_DIR"
