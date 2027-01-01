# Research archive — Look-Through Policy Under Incomplete Information

This repository is the cloud research archive for the paper and thesis project. It separates the manuscript, runnable model inputs, numerical outputs, research notes, source literature, and audit material.

## Repository map

- `manuscript/article/`: LaTeX manuscript, section sources, tables, bibliography, and figure documentation.
- `model/`: MATLAB driver and the prepared data file it reads.
- `results/`: exported numerical results, policy grids, prediction checks, robustness outputs, and run reports.
- `research-notes/defense/`: six substantial Persian technical/defense notes.
- `papers/`: existing literature archive and its INDEX; retained in place.
- `data/source-documents/`: source documents used in preparing empirical data.
- `audit/`: file inventories, scan reports, source/citation audit materials, and the full final-check record.
- `admin/github-traffic/`: repository traffic snapshots, separate from research results.

## Reproducibility notes

1. `model/iran_data.csv` is the prepared quarterly input consumed by the MATLAB manager, not an untouched source database. The source document is archived separately under `data/source-documents/`.
2. Keep `Iran_Paperr.m` and `iran_data.csv` together. The MATLAB manager expects the data file in its working folder; start MATLAB with `model/` as the Current Folder.
3. Compile the article from `manuscript/article/`; its relative paths to `sections/`, `tables/`, `figures/`, `preamble.tex`, and `references.tex` are preserved.
4. The article archive currently contains figure captions and a build manifest, but not the actual exported figure files. When adding figures, keep PDF (vector/print/LaTeX) and PNG (preview/AI visual inspection) when available. Keep underlying numeric CSVs as the authoritative source for values.
5. No research files were deleted. The literature archive remains under `papers/`; this reorganization changes paths only.

## Public-repository hygiene

Do not add credentials, access tokens, private personal data, or files you are not authorized to redistribute.
