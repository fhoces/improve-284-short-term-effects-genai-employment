# Code written from the paper: Table 2, Panel A of Hui, Reshef and Zhou

**This folder holds code and no result.** The scripts were written from the paper and have never been run on the authors' data,
which are not public. They were run only on made-up files, to show that they work. No number of the paper has been reproduced.

What was done, how it was checked and what is missing: [the report](../IMPROVEMENT-REPORT.md). Pages below are of the authors' copy of
12 October 2024.

## Scripts
- `code/00_switches.R`: each step the paper leaves open, as a switch with a default. An environment variable changes one, for example
  `SW_post_month=2022-12`. An unknown value stops the run. The reasons are in `CHOICES.md`.
- `code/01_sample.R`: single-occupation filter, first-job filter, at least one job, treated flag, image-treated occupations left out. Writes
  `sample_freelancers.csv` and `sample_counts.csv`.
- `code/02_panel.R`: freelancer-by-month panel, January 2022 to April 2023; winsorizing; controls from the history before each month; Post.
  Writes `panel.csv` and `table1.csv` (part of Table 1; jobs and earnings before and after winsorizing).
- `code/03_estimate.R`: equation 1 for the five columns of Table 2, Panel A, with freelancer and month effects and errors clustered by
  occupation. Writes `table2_panelA.csv`.
- `test/run_test.sh`: makes up files, runs the scripts three times (defaults, then the switches off their defaults) and compares sample, panel,
  coefficients and standard errors with a second calculation in Python. Keeps only `test/RESULT.txt` (passed or failed).

## Inputs
`code/00_layout.md` describes the two files needed, `jobs.csv` and `freelancers.csv`. The lists `code/treated_text.csv` and
`code/treated_image.csv` hold only the words the paper prints. Fill the column `platform_occupation` with the platform's labels first: the
scripts stop while it is empty.

## Running
R 4.4 with data.table 1.16 and fixest 0.14. The test also needs Python 3 with numpy.

    bash test/run_test.sh
    Rscript code/01_sample.R <data_dir> <out_dir> [<folder of the treated lists>]
    Rscript code/02_panel.R <data_dir> <out_dir>
    Rscript code/03_estimate.R <out_dir>

## Printed numbers for a holder of the data to compare with, in this order
All are printed by the authors. None comes from this code.
1. 568,647 freelancers in 215 occupations collected (p. 37). About 85 percent in a single occupation (p. 8). 79,322 in the text sample (p. 27).
2. The limits of the first-job filter lie near the 10th and 90th percentiles (pp. 7 and 37).
3. Table 1, text sample (p. 27): US-based 0.16; worked in month 0.18; monthly jobs mean 0.35, SD 1.29; monthly earnings mean 180.7, SD 1,623.2,
   95th percentile 570; mean monthly score 4.81.
4. Table 2, Panel A (p. 28), columns 1 to 5: -0.020 (0.004), -0.052 (0.016), -0.012 (0.002), -0.047 (0.011), -0.051 (0.033). Observations
   1,236,052 in columns 1 to 3, then 171,541 and 174,697. Clusters 195, 195, 195, 193, 193. Adjusted R2 0.41, 0.34, 0.32, 0.30, 0.46.
5. Table A1, Panel A, without controls (p. 32): -0.015 (0.006) and -0.035 (0.023), 1,236,052 observations.

**The default panel rule cannot give 1,236,052 observations.** With all 16 months for each of 79,322 freelancers the panel has 1,269,152 rows,
33,100 more. No full 16-month panel can have 1,236,052 rows, which is not a multiple of 16. The paper does not state the rule. Run
`SW_panel_rule=from_first_job` too, and expect that the authors' own rule may be a third one. In columns 4 and 5 the scripts use the same months, so by default
their two counts are equal, unlike the printed ones.
