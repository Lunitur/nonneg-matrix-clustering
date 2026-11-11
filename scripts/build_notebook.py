"""Izradi bilježnicu iz Julia percent ćelija; .jl je izvorni dokument."""

import hashlib
import json
from pathlib import Path


root = Path(__file__).resolve().parent.parent
cells = []
kind = None
lines = []


def flush_cell():
    if kind is None:
        return
    source = "".join(lines).strip("\n") + "\n"
    cell = {
        "cell_type": kind,
        "id": hashlib.sha256(f"{len(cells)}:{source}".encode()).hexdigest()[:12],
        "metadata": {},
        "source": source.splitlines(True),
    }
    if kind == "code":
        cell.update(execution_count=None, outputs=[])
    cells.append(cell)


for line in (root / "primjer.jl").read_text(encoding="utf-8").splitlines(True):
    if line.startswith("# %%"):
        flush_cell()
        kind = "markdown" if "[markdown]" in line else "code"
        lines = []
    elif kind == "markdown":
        lines.append(line[2:] if line.startswith("# ") else line.removeprefix("#"))
    else:
        lines.append(line)
flush_cell()

notebook = {
    "cells": cells,
    "metadata": {
        "kernelspec": {"display_name": "Julia NMF", "language": "julia", "name": "julia-nmf"},
        "language_info": {"name": "julia", "file_extension": ".jl"},
    },
    "nbformat": 4,
    "nbformat_minor": 5,
}
(root / "NMF-BBC.ipynb").write_text(
    json.dumps(notebook, ensure_ascii=False, indent=1) + "\n", encoding="utf-8"
)
