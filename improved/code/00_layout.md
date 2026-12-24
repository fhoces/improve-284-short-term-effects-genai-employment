# Layout of the input files

The paper prints no variable names. Every name below is ours (marked "ours"). The authors' data (a scrape of the platform's
freelancer pages, the paper's Appendix B) are not published, so a holder of the data must produce these files.
Each file is a csv with a header line. Lines before the header (notes, comments) are skipped.

## jobs.csv: one line per completed job (p. 37)
| variable (ours) | meaning |
|---|---|
| freelancer_id | the platform's id of the freelancer |
| job_id | the platform's id of the job; one line per job (a job listed twice stops the run); breaks ties between jobs that start on one day |
| start_date | date the job started, YYYY-MM-DD. A job without one is left out, and the scripts print how many. Outcomes are aggregated by this date (p. 8) |
| earnings | what the freelancer earned on the job, in dollars. Missing is read as 0 |
| feedback_score | the employer's feedback score for the job; empty when the job has none |

All of the freelancer's history is needed, also jobs before January 2022 (they feed the controls and the fraud filter).

## freelancers.csv: one line per freelancer and occupation held (p. 37)
| variable (ours) | meaning |
|---|---|
| freelancer_id | as above |
| occupation_l1 | the platform's first layer (industry). Not used by the scripts; kept so the layers are complete |
| occupation_l2 | the second layer (subindustry). The single-occupation filter works here by default (switch occ_filter_level) |
| occupation_l3 | the finest layer, 215 occupations in the paper. Treatment and clusters work here |
| country | country code of the freelancer; "US" counts as US-based in the table of means |

A freelancer who holds several occupations has several lines. The order of the lines matters only for switch l3_assign.

## treated_text.csv and treated_image.csv (in this folder)
Columns: label (the phrase the paper prints), paper_page, platform_occupation (to be filled by the holder: the platform's
occupation_l3 label that the phrase stands for; repeat the line for several labels). The scripts stop while
platform_occupation is empty. The paper prints only phrases, so this mapping is the one input nobody but a holder can make.

## What the scripts write (folder given on the command line)
sample_freelancers.csv, sample_counts.csv (01); panel.csv, table1.csv (02); table2_panelA.csv (03).
