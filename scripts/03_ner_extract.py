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
