"""Build the static SQL playground (web/ -> site/) for a free static host.

Copies the page, the Chinook database and every query in sql/ into site/, with
the question, the answer and the techniques taken from the README table.
"""
from __future__ import annotations

import json
import re
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "site"


def md(text: str) -> str:
    """The little Markdown the README table uses: **bold**, *italic*, `code`."""
    text = re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", text)
    text = re.sub(r"\*(.+?)\*", r"<i>\1</i>", text)
    return re.sub(r"`([^`]+)`", r"\1", text)


def readme_rows() -> dict[int, dict]:
    rows = {}
    for line in (ROOT / "README.md").read_text(encoding="utf-8").splitlines():
        m = re.match(r"^\| (\d+) \| (.+?) \| (.+?) \| (.+?) \|$", line)
        if m:
            rows[int(m.group(1))] = {"short": m.group(2).strip(), "answer": md(m.group(3).strip()), "techniques": md(m.group(4).strip())}
    return rows


def main() -> None:
    shutil.rmtree(OUT, ignore_errors=True)
    shutil.copytree(ROOT / "web", OUT)
    shutil.copy(ROOT / "data" / "chinook.sqlite", OUT / "chinook.sqlite")
    shutil.copy(ROOT / "data" / "LICENSE-chinook.md", OUT / "LICENSE-chinook.md")
    rows = readme_rows()
    questions = []
    for path in sorted((ROOT / "sql").glob("*.sql")):
        n = int(path.name[:2])
        sql = path.read_text(encoding="utf-8").strip() + "\n"
        first = sql.splitlines()[0]
        question = re.sub(r"^--\s*Q\d+\.\s*", "", first).strip()
        info = rows.get(n, {})
        questions.append({"n": n, "file": path.name, "question": question, "short": info.get("short", question),
                          "answer": info.get("answer", ""), "techniques": info.get("techniques", ""), "sql": sql})
    (OUT / "queries.json").write_text(json.dumps({"questions": questions}, indent=1), encoding="utf-8")
    print(f"{OUT}: {len(questions)} queries")


if __name__ == "__main__":
    main()
