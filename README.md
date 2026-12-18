# Demonstration: an AI agent in a codespace

Author: Tiago Jacinto. Topic: the classroom case, hypertension (the project of session 2). IIS 2026/27, MEDS, FMUP.

This repository is for the demonstration of session 5: give an AI agent (OpenCode) one task on a branch, read its diff, check one number, and record the use. The report has no figure: the agent adds it.

Students: make your own copy with "Use this template", then follow the agent worksheet of session 5 on the course site (tiagojacinto.eu/iis-2627).

All data are synthetic. They describe no real person.

## Files

| File or folder | What it is |
|---|---|
| `iis-project.Rproj` | The RStudio project. Open it with a double-click |
| `data/raw/` | Your dataset and its dictionary. Never change these files |
| `data/processed/` | Clean tables. The scripts write them. Git ignores them |
| `scripts/` | The R scripts. Their names start with a number: run them in that order |
| `figures/` | Figures that the scripts save. Git ignores them |
| `dictionary.csv` | Dictionary of the variables that you create or collect |
| `code-list.csv` | The code list of the case definition (session 4) |
| `report.qmd` | The report. Render it to HTML and Word |
| `presentation.qmd` | The slides of the presentation |
| `references.bib`, `vancouver.csl` | References and citation style |
| `questionnaire/` | The LimeSurvey form of session 4 (`.lss`) and its export |
| `ai-declaration.md` | Use of AI in the project |
| `AGENTS.md` | Rules for an AI agent in this repository |
| `opencode.json` | Permission rules for OpenCode: it asks before each edit and each command, and it cannot push |
| `CODECHECK.md` | How another student tests this project |
| `codespace-setup.sh` | Installs R, the R packages, Quarto and OpenCode in a GitHub codespace. Run it with `bash codespace-setup.sh` |

## How to run

1. Install the R packages: tidyverse, here, janitor, gtsummary. In a codespace, run `bash codespace-setup.sh`: it installs R, the packages, Quarto and OpenCode.
2. Open `iis-project.Rproj` in RStudio.
3. Run the scripts in `scripts/` in the order of their numbers: `01-import-clean.R`, then `02-summaries.R`.
4. Render `report.qmd`. The result is `report.html` and `report.docx`.

Write the steps so that someone who did not work on the project can follow them.

## Expected results

Git ignores the rendered report. The checker compares the render with this section. Keep it up to date.

- Number of patients in the analysis: [number]
- Main result: [one sentence with the number that answers the question]
- Table: [name or caption of the table in the report]
- Figures: [name or caption of each figure in the report]

## Licence

[Write your choice: licence of the code, licence of the text.]
