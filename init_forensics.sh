#!/usr/bin/env bash
set -euo pipefail

echo "Initializing forensic analysis repo structure..."

# --- Directory structure ---
mkdir -p scripts
mkdir -p data/raw
mkdir -p data/chunks
mkdir -p data/entities
mkdir -p data/graph
mkdir -p data/index
mkdir -p agent/tools

# --- Touch files ---
touch scripts/01_download.sh
touch scripts/02_clean_chunk.sh
touch scripts/clean_and_chunk.py
touch scripts/03_ner_extract.py
touch scripts/04_build_graph.py
touch scripts/05_build_index.py

touch agent/openclaw.config.json
touch agent/tools/query_entities.py
touch agent/tools/query_contexts.py

touch README.md

# --- Populate files with starter content ---

# 01_download.sh
cat << 'EOF' > scripts/01_download.sh
#!/usr/bin/env bash
set -euo pipefail

DATA_DIR="data/raw"
mkdir -p "$DATA_DIR"

echo "Place OCR text archives into $DATA_DIR and extract them manually:"
echo "  tar -xvf dataset.tar.gz -C $DATA_DIR"
EOF

chmod +x scripts/01_download.sh

# 02_clean_chunk.sh
cat << 'EOF' > scripts/02_clean_chunk.sh
#!/usr/bin/env bash
set -euo pipefail

RAW_DIR="data/raw"
CHUNK_DIR="data/chunks"
mkdir -p "$CHUNK_DIR"

python3 scripts/clean_and_chunk.py "$RAW_DIR" "$CHUNK_DIR"
EOF

chmod +x scripts/02_clean_chunk.sh

# clean_and_chunk.py
cat << 'EOF' > scripts/clean_and_chunk.py
import sys, pathlib

raw_dir = pathlib.Path(sys.argv[1])
out_dir = pathlib.Path(sys.argv[2])
out_dir.mkdir(parents=True, exist_ok=True)

CHUNK_SIZE = 1500  # approx characters per chunk

def clean(text: str) -> str:
    return text.replace('\r', ' ').strip()

for i, path in enumerate(raw_dir.rglob("*.txt")):
    txt = clean(path.read_text(errors="ignore"))
    for j, start in enumerate(range(0, len(txt), CHUNK_SIZE)):
        chunk = txt[start:start+CHUNK_SIZE]
        (out_dir / f"{i:07d}_{j:03d}.txt").write_text(chunk)
EOF

# 03_ner_extract.py
cat << 'EOF' > scripts/03_ner_extract.py
import sys, pathlib, json
import spacy

chunks_dir = pathlib.Path("data/chunks")
entities_dir = pathlib.Path("data/entities")
entities_dir.mkdir(parents=True, exist_ok=True)

nlp = spacy.load("en_core_web_trf")

for path in chunks_dir.glob("*.txt"):
    text = path.read_text()
    doc = nlp(text)
    people = [
        {"text": ent.text, "start": ent.start_char, "end": ent.end_char}
        for ent in doc.ents if ent.label_ == "PERSON"
    ]
    out = {
        "chunk_id": path.stem,
        "people": people,
        "text": text,
    }
    (entities_dir / f"{path.stem}.json").write_text(json.dumps(out))
EOF

# 04_build_graph.py
cat << 'EOF' > scripts/04_build_graph.py
import json, pathlib

entities_dir = pathlib.Path("data/entities")
graph_path = pathlib.Path("data/graph/contexts.json")
graph_path.parent.mkdir(parents=True, exist_ok=True)

contexts = []
for path in entities_dir.glob("*.json"):
    data = json.loads(path.read_text())
    names = [p["text"] for p in data["people"]]
    if not names:
        continue
    contexts.append({
        "chunk_id": data["chunk_id"],
        "names": names,
        "text": data["text"],
    })

graph_path.write_text(json.dumps(contexts))
EOF

# 05_build_index.py
cat << 'EOF' > scripts/05_build_index.py
import json, sqlite3, pathlib

graph_path = pathlib.Path("data/graph/contexts.json")
db_path = pathlib.Path("data/index/epstein.db")
db_path.parent.mkdir(parents=True, exist_ok=True)

conn = sqlite3.connect(db_path)
cur = conn.cursor()

cur.executescript("""
CREATE TABLE IF NOT EXISTS context (
  id INTEGER PRIMARY KEY,
  chunk_id TEXT,
  text TEXT
);
CREATE TABLE IF NOT EXISTS person (
  id INTEGER PRIMARY KEY,
  name TEXT
);
CREATE TABLE IF NOT EXISTS context_person (
  context_id INTEGER,
  person_id INTEGER
);
""")

name_cache = {}
def get_person_id(name):
    if name in name_cache:
        return name_cache[name]
    cur.execute("INSERT INTO person(name) VALUES (?)", (name,))
    pid = cur.lastrowid
    name_cache[name] = pid
    return pid

contexts = json.loads(graph_path.read_text())
for c in contexts:
    cur.execute("INSERT INTO context(chunk_id, text) VALUES (?, ?)", (c["chunk_id"], c["text"]))
    cid = cur.lastrowid
    for n in set(c["names"]):
        pid = get_person_id(n)
        cur.execute("INSERT INTO context_person(context_id, person_id) VALUES (?, ?)", (cid, pid))

conn.commit()
conn.close()
EOF

# openclaw.config.json
cat << 'EOF' > agent/openclaw.config.json
{
  "agents": {
    "epstein_expert": {
      "model": "qwen2.5-14b-instruct",
      "tools": ["query_entities", "query_contexts"],
      "system_prompt": "You are a forensic analyst over a structured database of Epstein-related documents. Always base answers on tool results and cite counts explicitly."
    }
  }
}
EOF

# query_entities.py
cat << 'EOF' > agent/tools/query_entities.py
import sqlite3, json

DB_PATH = "data/index/epstein.db"

def list_people_with_counts(limit=1000):
    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()
    cur.execute("""
      SELECT p.name, COUNT(cp.context_id) as appearances
      FROM person p
      JOIN context_person cp ON p.id = cp.person_id
      GROUP BY p.id
      ORDER BY appearances DESC
      LIMIT ?;
    """, (limit,))
    rows = cur.fetchall()
    conn.close()
    return [{"name": r[0], "count": r[1]} for r in rows]

if __name__ == "__main__":
    print(json.dumps(list_people_with_counts()))
EOF

# query_contexts.py
cat << 'EOF' > agent/tools/query_contexts.py
import sqlite3, json

DB_PATH = "data/index/epstein.db"

def list_contexts(limit=500):
    conn = sqlite3.connect(DB_PATH)
    cur = conn.cursor()
    cur.execute("""
      SELECT id, chunk_id, text FROM context LIMIT ?;
    """, (limit,))
    rows = cur.fetchall()
    conn.close()
    return [{"id": r[0], "chunk_id": r[1], "text": r[2]} for r in rows]

if __name__ == "__main__":
    print(json.dumps(list_contexts()))
EOF

# README.md
cat << 'EOF' > README.md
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

EOF

echo "Repository initialized successfully."
