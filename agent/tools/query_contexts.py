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
