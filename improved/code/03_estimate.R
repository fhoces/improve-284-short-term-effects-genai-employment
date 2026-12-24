# 03_estimate.R: equation 1, columns (1) to (5) of Table 2 Panel A. Usage: Rscript 03_estimate.R <out_dir>
# Needs <out_dir>/panel.csv from 02_panel.R. Writes <out_dir>/table2_panelA.csv.
suppressPackageStartupMessages({library(data.table); library(fixest)})
args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 1) stop("usage: Rscript 03_estimate.R <out_dir>")
here <- dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))
source(file.path(here, "00_switches.R"))
sw <- get_sw()
out_dir <- args[1]
d <- fread(file.path(out_dir, "panel.csv"))
d[, `:=`(ihs_jobs = ihs(n_jobs_w), ihs_inc = ihs(income_w),
         ihs_past_income = ihs(past_income), ihs_prev_jobs = if (sw$prev_jobs_form == "ihs") ihs(prev_jobs) else as.numeric(prev_jobs))]
setDT(d)

ctrl <- "post_treat + score + score_missing + ihs_past_income + ihs_prev_jobs"
cols <- list(
  list(col = 1, y = "ihs_jobs", sub = quote(TRUE)),
  list(col = 2, y = "ihs_inc",  sub = quote(TRUE)),
  list(col = 3, y = "worked",   sub = quote(TRUE)),                 # extensive margin, indicator
  list(col = 4, y = "ihs_jobs", sub = quote(n_jobs > 0)),            # intensive margin, months with a job
  list(col = 5, y = "ihs_inc",  sub = if (sw$income_months == "worked") quote(n_jobs > 0) else quote(income > 0)))

run <- function(cc, rm) {
  s <- d[eval(cc$sub)]
  f <- as.formula(paste0(cc$y, " ~ ", ctrl, " | freelancer_id + month"))
  fit <- feols(f, data = s, cluster = ~occ_l3, fixef.rm = rm, notes = FALSE)
  kept <- s
  rem <- fit$obs_selection$obsRemoved
  if (!is.null(rem)) kept <- s[rem]
  list(fit = fit, n = nobs(fit), k = uniqueN(kept$occ_l3))
}
res <- rbindlist(lapply(cols, function(cc) {
  a <- run(cc, "none"); b <- run(cc, "singleton")
  use <- if (sw$singletons == "singleton") b else a
  data.table(column = cc$col, outcome = cc$y,
             coefficient = unname(coef(use$fit)["post_treat"]),
             std_error = unname(se(use$fit)["post_treat"]),
             observations = use$n, clusters = use$k,
             observations_singletons_kept = a$n, observations_singletons_dropped = b$n,
             adj_r2 = unname(r2(use$fit, "ar2")))
}))
fwrite(res, file.path(out_dir, "table2_panelA.csv"))
cat("03_estimate done\n")
