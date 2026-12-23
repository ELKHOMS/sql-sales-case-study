"""The static SQL playground ships exactly the tested queries, with their README answers."""
import json
import sqlite3
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def test_playground_build(tmp_path):
    subprocess.run([sys.executable, str(ROOT / "scripts" / "build_web.py")], check=True, capture_output=True)
    site = ROOT / "site"
    questions = json.loads((site / "queries.json").read_text(encoding="utf-8"))["questions"]
    assert [q["n"] for q in questions] == list(range(1, 15))
    assert all(q["answer"] and q["short"] for q in questions)
    for q in questions:
        assert q["sql"].strip() == (ROOT / "sql" / q["file"]).read_text(encoding="utf-8").strip()
    with sqlite3.connect(f"file:{site / 'chinook.sqlite'}?mode=ro", uri=True) as con:
        for q in questions:
            rows = con.execute(q["sql"]).fetchall()
            expected = (ROOT / "results" / q["file"].replace(".sql", ".csv")).read_text(encoding="utf-8").strip().splitlines()
            assert len(rows) == len(expected) - 1, q["file"]
    for f in ("index.html", "app.js", "style.css", "LICENSE-chinook.md"):
        assert (site / f).exists()
