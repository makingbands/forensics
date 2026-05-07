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
