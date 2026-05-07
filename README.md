# Forensics: Epstein Document Analysis Framework

This project provides an open, transparent, reproducible pipeline for analyzing the Epstein document corpus using open-source tools.

## Pipeline Overview

1. Ingest OCR text
2. Clean + chunk text
3. Run NER to extract individuals
4. Build co-occurrence contexts
5. Index into SQLite
6. Query via an agent interface

## Goals

- Provide journalists, investigators, and victims with transparent tools
- Avoid hallucinations by grounding all answers in structured data
- Enable reproducible forensic analysis

