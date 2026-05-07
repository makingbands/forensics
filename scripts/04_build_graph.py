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
