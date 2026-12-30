# Improvement report: code for the main table of the freelancer employment study

| | |
|---|---|
| Study | The short-term effects of generative artificial intelligence on employment: Evidence from an online labor market |
| Authors | Hui, Reshef and Zhou, 2024 (Organization Science 35(6), https://doi.org/10.1287/orsc.2023.18441) |
| Version used | The authors' copy dated 12 October 2024, 37 pages, linked from https://www.orenreshef.com/research.html; the journal's online appendix of 28 August 2024 as a second source |
| Census score before | 2 of 6: method described in detail; no code or data published |
| Census score after | 3 of 6: the code now exists; it cannot run on the authors' data, which are not public; mark "our code, never run on the authors' data; treated occupations not in the paper" |
| Date | 23 December 2026 |
| Done by | Sonnet 5.5 (code), Opus 5.6 (second check and corrections), under the census project's improvement protocol |
| Cost | 3.21 dollars at API list prices: 0.92 for the searches, the code and its checks and 2.29 for the second check and this repository |

## 1. Summary
The authors describe their method in detail and published neither code nor data. This improvement adds R code, written from the paper, from the job histories to the five columns of the main table (Table 2, Panel A). **It has no result: the code has never been run on the authors' data, and no number of the paper has been reproduced or tested.** The score moves from 2 to 3 because the code now exists, and for no other reason.

## 2. What the authors published
No code and no data were found. Places searched on 23 December 2026: DataCite, which registers the packages of Harvard Dataverse, openICPSR, Zenodo, Dryad and others: no candidate. GitHub, by words of the title and by the second author's name: nothing related. Zenodo, Figshare and Dryad by words of the title: nothing related. OSF refuses scripts and was not searched. The journal's online appendix holds no code, no data, no data statement and no list of occupations. The authors' and their institutions' pages, read in November 2026, link no code or data. The journal's article page refuses scripts and was not read, so a data statement there would have been missed.

## 3. What was improved
Everything is in `improved/`. The first script builds the sample: one occupation, the first-job filter, at least one job, the treated flag, image-treated occupations left out. The second turns job histories into a freelancer-by-month panel for January 2022 to April 2023, winsorizes the outcomes, builds the controls from the history before each month and writes part of the paper's Table 1. The third estimates equation 1 with freelancer and month effects and errors clustered by occupation.
Each step the paper leaves open is a switch with a default or a fixed rule, listed with its reason. The folder also describes the two data files the code needs, and holds the two lists of treated occupations with only the words the paper prints.

## 4. How it was checked
- Second calculation. A second agent wrote its own version of the sample, the panel and the regressions from the paper before reading the code. On the same made-up files the two gave the same sample, panel, coefficients and standard errors in columns 1 to 4. Column 5 differed: the code used months with income above zero, while the paper conditions on months with a job. The code was corrected.
- Test. A shorter form of that second calculation is now the test. It runs on made-up files under the defaults and with the switches off their defaults. All checks pass.
- Planted errors. The first test caught 10 of 20 errors planted in the code. The present one catches those 20 and 8 more.
- Against the authors: nothing. No check with their data or their printed numbers is possible. The printed counts are listed in `improved/README.md` for a holder of the data.

## 5. What it does not do
- It does not reproduce, support or question any number of the paper. The made-up files say nothing about the study.
- It does not define the treated and comparison occupations. The paper names them by example, and the platform's labels are not in it.
- It does not show that the defaults are the authors' choices. One is known not to be: the default panel has all 16 months for each freelancer and cannot give the printed 1,236,052 observations. For 79,322 freelancers it has 33,100 rows more. The paper does not state the rule.
- The event study (equation 2) and the image-tool panel were not written.

## 6. Choices the paper does not state
Eighteen, in `improved/CHOICES.md`. Those most likely to matter for the main numbers: the first month of Post, the panel rule, how past income and the feedback score are built, and the average in the first-job filter. On the last one the default departs from the literal words. The paper compares the first job with the average of the first five. With the first job inside that average, the upper limit of 500 percent would remove nobody, so the default takes jobs 2 to 5. The literal reading is a switch (`SW_fraud_ref=incl_first`).

## 7. How to get the data
The authors collected profiles and job histories from the platform's interfaces, as they stood in April 2023. No public copy was found, and only the authors are known to hold them. No new collection from the platform was tried. This repository holds no data.

## 8. How to run it
R 4.4 with data.table and fixest; Python 3 with numpy for the test. From the folder `improved/`:

    bash test/run_test.sh                                # made-up files, under a minute

With the data, after filling the treated lists:

    Rscript code/01_sample.R <data_dir> <out_dir>
    Rscript code/02_panel.R <data_dir> <out_dir>
    Rscript code/03_estimate.R <out_dir>

## 9. Files
`improved/`: `README.md`, `CHOICES.md` and `out/choices.tsv` (the same table), `code/` (switches, three scripts, the layout of the data, the two treated lists), `test/` (made-up files, second calculation, runner, `RESULT.txt`).
