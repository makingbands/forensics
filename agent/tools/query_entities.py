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
