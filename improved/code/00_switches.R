# Switches for every step the paper states without its parameters (numbers 6a to 6h).
# Pages are of the paper; the reasons are in ../CHOICES.md. Override one with an environment variable
# SW_<name>, for example: SW_post_month=2022-12 Rscript 02_panel.R ...
# The paper = the authors' copy of 12 October 2024, 37 pages.

sw_default <- list(
  # 6a. First month of Post. p. 11; the event study leaves out October 2022 (p. 25), so November is the first month after.
  #     Alternative: 2022-12, since the release was on 30 November.
  post_month = "2022-11",
  # 6b. Winsorizing. p. 8: the 99 percent level. Scope is not stated. Only the top tail is cut: more than one month in
  #     a hundred has no job, so the bottom 1 percent is zero and cutting it changes nothing.
  #     winsor_q: upper quantile. winsor_scope: "all" (all freelancer-months of the text sample) or "by_month".
  winsor_q = "0.99",
  winsor_scope = "all",
  # 6c. Panel rule, not stated. "full": every kept freelancer in every month of the window. This cannot give the printed
  #     1,236,052 rows (p. 28), which is not a multiple of 16.
  #     "from_first_job": months from the month of the freelancer's first job in the data on.
  panel_rule = "full",
  #     Singleton groups: "none" keeps them (a full panel has none in columns 1 to 3), "singleton" drops them as reghdfe does.
  #     03_estimate.R always reports the observation count under both.
  singletons = "none",
  # 6d. Occupation level. p. 37. occ_filter_level: layer of the single-occupation filter ("l2" or "l3").
  #     l3_assign: how a freelancer with several finest-layer occupations inside one layer-two occupation is assigned:
  #     "first" = treated status and cluster from the first one listed; "any" = treated if any is treated, cluster from the first.
  occ_filter_level = "l2",
  l3_assign = "first",
  # 6e. Fraud filter. pp. 7 and 37. fraud_ref: jobs the average is taken over.
  #     "others" = jobs 2 to 5 (first job outside the average); "incl_first" = jobs 1 to 5. See CHOICES.md: with
  #     "incl_first" the upper limit (500 percent) can never bind. Freelancers with too few jobs are kept.
  fraud_ref = "others",
  fraud_lo = "0.05",
  fraud_hi = "5",
  # 6f. Controls. p. 11. score_mode: "cum_prev" = mean feedback score of all jobs started before the month;
  #     "same_month" = mean score of jobs started in the month. past_income: "prev_month" = income of the previous month;
  #     "mean_to_date" = mean monthly income over all months before (from the first job on).
  score_mode = "cum_prev",
  past_income = "prev_month",
  #     prev_jobs_form: "ihs" = count of previous jobs with the inverse hyperbolic sine; "raw" = the count itself.
  prev_jobs_form = "ihs",
  # Columns (4) and (5). p. 13: both on months with at least one job ("worked"). Alternative for column (5):
  #     "income_positive" = months with income above zero.
  income_months = "worked",
  # 6h. "At least one job completed on the platform" (p. 37): "ever" or "in_window".
  ever_job = "ever",
  # Window. p. 8: January 2022 through April 2023.
  start_month = "2022-01",
  end_month = "2023-04"
)

sw_allowed <- list(
  winsor_scope = c("all", "by_month"), panel_rule = c("full", "from_first_job"), singletons = c("none", "singleton"),
  occ_filter_level = c("l2", "l3"), l3_assign = c("first", "any"), fraud_ref = c("others", "incl_first"),
  score_mode = c("cum_prev", "same_month"), past_income = c("prev_month", "mean_to_date"), prev_jobs_form = c("ihs", "raw"),
  income_months = c("worked", "income_positive"), ever_job = c("ever", "in_window")
)

get_sw <- function() {
  sw <- sw_default
  for (n in names(sw)) {
    v <- Sys.getenv(paste0("SW_", n), unset = NA)
    if (!is.na(v) && nzchar(v)) sw[[n]] <- v
    if (n %in% names(sw_allowed) && !(sw[[n]] %in% sw_allowed[[n]]))
      stop("SW_", n, " is '", sw[[n]], "'; allowed: ", paste(sw_allowed[[n]], collapse = ", "))
  }
  sw
}

# Read a csv whose header starts with `key`; any lines before it (comments, notes) are skipped.
read_in <- function(path, key) {
  data.table::fread(path, skip = key, na.strings = c("", "NA"), colClasses = NULL)
}

# The job file, read the same way by 01 and 02. A job listed twice stops the run. A job with no start date cannot be
# placed in a month or in the order of jobs: it is left out, and the number is printed. No earnings = zero (choice C13).
read_jobs <- function(data_dir) {
  jobs <- read_in(file.path(data_dir, "jobs.csv"), "freelancer_id")
  if (anyDuplicated(jobs, by = c("freelancer_id", "job_id"))) stop("jobs.csv lists a job of a freelancer more than once")
  jobs[, start_date := as.Date(start_date)]
  if (anyNA(jobs$start_date)) cat("jobs left out, no start date:", sum(is.na(jobs$start_date)), "\n")
  jobs <- jobs[!is.na(start_date)]
  jobs[is.na(earnings), earnings := 0]
  jobs[]
}

month_of <- function(d) format(as.Date(d), "%Y-%m")
month_seq <- function(a, b) {
  s <- seq(as.Date(paste0(a, "-01")), as.Date(paste0(b, "-01")), by = "month")
  format(s, "%Y-%m")
}
ihs <- function(x) asinh(x)
