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
