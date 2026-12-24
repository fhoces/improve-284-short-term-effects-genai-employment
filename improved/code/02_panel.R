# 02_panel.R: freelancer-by-month panel. Usage: Rscript 02_panel.R <data_dir> <out_dir>
# Needs <out_dir>/sample_freelancers.csv from 01_sample.R. Writes panel.csv and table1.csv in <out_dir>.
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 2) stop("usage: Rscript 02_panel.R <data_dir> <out_dir>")
here <- dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))
source(file.path(here, "00_switches.R"))
sw <- get_sw()
data_dir <- args[1]; out_dir <- args[2]

smp  <- fread(file.path(out_dir, "sample_freelancers.csv"))
jobs <- read_jobs(data_dir)
jobs <- jobs[freelancer_id %in% smp$freelancer_id]
mi <- function(m) as.integer(substr(m, 1, 4)) * 12L + as.integer(substr(m, 6, 7)) - 1L   # month index
jobs[, midx := mi(month_of(start_date))]

# Job to freelancer-month, over the whole history (jobs started before the window feed the controls).
jm <- jobs[, .(n_jobs = .N, income = sum(earnings),
               score_sum = sum(feedback_score, na.rm = TRUE), score_n = sum(!is.na(feedback_score))),
           by = .(freelancer_id, midx)]
setorder(jm, freelancer_id, midx)
jm[, `:=`(cum_jobs = cumsum(n_jobs), cum_inc = cumsum(income),
          cum_ssum = cumsum(score_sum), cum_sn = cumsum(score_n)), by = freelancer_id]
first_m <- jm[, .(first_midx = min(midx)), by = freelancer_id]

months <- month_seq(sw$start_month, sw$end_month)
pan <- CJ(freelancer_id = smp$freelancer_id, month = months)
pan[, midx := mi(month)]
pan <- merge(pan, first_m, by = "freelancer_id", all.x = TRUE)
pan <- merge(pan, smp, by = "freelancer_id")

# Panel rule (6c).
if (sw$panel_rule == "from_first_job") pan <- pan[midx >= first_midx]

# Outcomes in the month (job start date; the whole earnings go to the start month).
pan <- merge(pan, jm[, .(freelancer_id, midx, n_jobs, income, score_sum, score_n)],
             by = c("freelancer_id", "midx"), all.x = TRUE)
for (v in c("n_jobs", "income", "score_sum", "score_n")) pan[is.na(get(v)), (v) := 0]
pan[, worked := as.integer(n_jobs > 0)]

# Controls (6f), from the history before the month. Lookups: last history row at or before month t-1.
pan[, midx_prev := midx - 1L]
cum <- jm[, .(freelancer_id, midx_prev = midx, cum_jobs, cum_inc, cum_ssum, cum_sn)]
setkey(cum, freelancer_id, midx_prev)
pan <- cum[pan, on = .(freelancer_id, midx_prev), roll = TRUE]   # rolls the last earlier row forward
for (v in c("cum_jobs", "cum_inc", "cum_ssum", "cum_sn")) pan[is.na(get(v)), (v) := 0]
prev <- jm[, .(freelancer_id, midx_prev = midx, prev_income = income)]
pan <- merge(pan, prev, by = c("freelancer_id", "midx_prev"), all.x = TRUE)
pan[is.na(prev_income), prev_income := 0]
if (sw$past_income == "mean_to_date") {
  nm <- pan[, pmax(0L, midx_prev - first_midx + 1L)]
  nm[is.na(nm)] <- 0L
  pan[, past_income := fifelse(nm > 0, cum_inc / nm, 0)]
} else {
  pan[, past_income := prev_income]
}
pan[, prev_jobs := cum_jobs]
if (sw$score_mode == "cum_prev") {
  pan[, score_missing := as.integer(cum_sn == 0)]
  pan[, score := fifelse(cum_sn > 0, cum_ssum / pmax(cum_sn, 1), 0)]
} else {
  pan[, score_missing := as.integer(score_n == 0)]
  pan[, score := fifelse(score_n > 0, score_sum / pmax(score_n, 1), 0)]
}

# Winsorizing (6b), top tail, jobs and income, on the rows kept above.
q <- as.numeric(sw$winsor_q)
wins <- function(x) pmin(x, quantile(x, q, type = 7))
if (sw$winsor_scope == "by_month") {
  pan[, n_jobs_w := wins(n_jobs), by = month]; pan[, income_w := wins(income), by = month]
} else {
  pan[, n_jobs_w := wins(n_jobs)]; pan[, income_w := wins(income)]
}

# Treatment (6a).
pan[, post := as.integer(month >= sw$post_month)]
pan[, post_treat := post * treated]

setcolorder(pan, c("freelancer_id", "month", "occ_l3", "treated", "post", "post_treat"))
fwrite(pan[, .(freelancer_id, month, occ_l3, treated, post, post_treat, n_jobs, income, n_jobs_w, income_w, worked,
               score, score_missing, past_income, prev_jobs)], file.path(out_dir, "panel.csv"))

# Table 1 layout (text sample): mean, SD, 95th percentile. The paper does not say whether Table 1 is before or after
# winsorizing, so both are written.
sm <- function(name, x) data.table(variable = name, mean = mean(x, na.rm = TRUE), sd = sd(x, na.rm = TRUE),
                                   p95 = quantile(x, 0.95, na.rm = TRUE, names = FALSE))
t1 <- rbindlist(list(
  sm("US-based (freelancer)", as.numeric(smp$country == "US")),
  sm("worked in month", pan$worked),
  sm("monthly number of jobs (raw)", pan$n_jobs),
  sm("monthly number of jobs (winsorized)", pan$n_jobs_w),
  sm("monthly earnings (raw)", pan$income),
  sm("monthly earnings (winsorized)", pan$income_w),
  sm("mean score of the month (months with a score)", pan[score_n > 0, score_sum / score_n])))
t1[, `:=`(freelancer_months = nrow(pan), freelancers = uniqueN(pan$freelancer_id))]
fwrite(t1, file.path(out_dir, "table1.csv"))
cat("02_panel done\n")
