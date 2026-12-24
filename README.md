# Improvement of "The short-term effects of generative artificial intelligence on employment: Evidence from an online labor market" (Hui, Reshef and Zhou)

Organization Science 35(6), 2024. The version used is the authors' copy of 12 October 2024.

**What was improved, and how it was checked: see the report, [IMPROVEMENT-REPORT.md](IMPROVEMENT-REPORT.md).**

This repository holds one improvement made by the census of quantitative analyses of AI and the US economy: R code, written from the paper by the
census project, for the main table (Table 2, Panel A). **It holds code and no result.** The authors' data are not public, so the code has been
run only on made-up files. Everything is in `improved/`. It holds none of the authors' materials and no data.

## Where to get the original materials

- **The paper**: https://doi.org/10.1287/orsc.2023.18441. The authors' copy is linked from https://www.orenreshef.com/research.html. No code and
  no data of the authors were found. Section 2 of the report lists the places searched.
- **The data**, freelancer profiles and job histories from the platform as of April 2023: not public. Only the authors are known to hold them.

## Running

R 4.4 with data.table and fixest, and Python 3 with numpy. From `improved/`:

    bash test/run_test.sh        # made-up files, under a minute

The commands for a holder of the data are in `improved/README.md`.
