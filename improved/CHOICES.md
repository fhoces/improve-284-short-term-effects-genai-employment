# Choices the paper does not settle

Pages are of the authors' copy of 12 October 2024. None of these defaults could be compared with the authors' data. `out/choices.tsv` is the same table.

| choice | options | default | why | place in the paper | where in the code |
|---|---|---|---|---|---|
| C1 first month of Post | November 2022 / December 2022 | November 2022 | the words can be read as from November or after November; the event study leaves out October 2022 and draws its line before November, so November is the first month after. The release was on 30 November, which makes December the alternative | pp. 11 and 25 | switch post_month |
| C2 winsorizing, tail | top 1 percent / both tails | top 1 percent, before the transform, quantile by linear interpolation | the paper gives the 99 percent level; the 2023 working paper gives 1 and 99 percent. The two are the same here: far more than 1 percent of months have no job, so the bottom 1 percent is already zero | p. 8 | switch winsor_q |
| C3 winsorizing, scope | all months of the text sample together / month by month | all months together | not stated | p. 8 | switch winsor_scope |
| C4 panel rule | every kept freelancer in all 16 months / from the month of the first job on | all 16 months | not stated. The default cannot give the printed 1,236,052 observations, which is not a multiple of 16; the alternative can give any count. A holder of the data should run both | pp. 27 and 28 | switch panel_rule |
| C5 freelancers with one observation | kept / dropped | kept; both counts are always written | the software is not named. In a full panel nobody has one observation in columns 1 to 3, so this choice cannot explain the count there; it matters in columns 4 and 5 | p. 28 | switch singletons |
| C6 layer of the single-occupation filter | layer two / finest layer | layer two | Appendix B says layer two; the text says a single occupation | pp. 8 and 37 | switch occ_filter_level |
| C7 several finest-layer occupations inside one layer two | first listed gives treatment and cluster / treated if any is treated, cluster from the first | first listed | not stated | not stated | switch l3_assign |
| C8 average in the fraud filter | jobs 2 to 5 / jobs 1 to 5 | jobs 2 to 5; freelancers with one job stay | the paper says the first five jobs. Taken with the first job inside, the first job can never exceed five times the average (earnings not negative, at most five jobs), so the upper limit would remove nobody, while the paper puts it near the 90th percentile. The literal reading is one switch away | pp. 7 and 37 | switch fraud_ref |
| C9 feedback score | mean of all earlier jobs / mean of the month's jobs | mean of all jobs started before the month; 0 plus an indicator where there is none | the paper names an average score and an indicator, not the months it covers | p. 11 | switch score_mode |
| C10 past monthly income | previous month / mean of the months before | previous month, from the full history, so January 2022 uses December 2021; not winsorized | not stated | p. 11 | switch past_income |
| C11 number of previous jobs | transformed / as it is | inverse hyperbolic sine, like past income | the sentence can be read either way | p. 11 | switch prev_jobs_form |
| C12 at least one job | ever / inside the window | ever | Appendix B sets no period | p. 37 | switch ever_job |
| C13 jobs without earnings | kept at zero / dropped | kept at zero | the job still counts in the number of jobs | not stated | fixed |
| C14 months in columns 4 and 5 | months with a job / for column 5, months with income above zero | months with a job in both | the paper conditions both columns on at least one job in the month | pp. 13 and 28 | switch income_months |
| C15 treated occupations | to be filled by a holder of the data | the paper's words only, platform labels empty | the platform's labels are not in the paper | pp. 9, 10 and 11 | treated_text.csv and treated_image.csv |
| C16 earnings of a job over several months | start month / spread over the job | all in the start month | the paper aggregates by start date and says nothing on long jobs | p. 8 | fixed |
| C17 clusters | finest-layer occupation / layer two | finest-layer occupation | the collection used 215 finest-layer occupations and the table has 195 clusters | pp. 12, 28 and 37 | fixed |
| C18 jobs without a start date | left out / stop | left out, the number is printed | they cannot be placed in a month | not stated | fixed |
