# 01_sample.R: freelancer sample. Usage: Rscript 01_sample.R <data_dir> <out_dir> [<treated_dir>]
# Reads <data_dir>/jobs.csv and <data_dir>/freelancers.csv (layout in 00_layout.md).
# Writes <out_dir>/sample_freelancers.csv and <out_dir>/sample_counts.csv.
suppressPackageStartupMessages(library(data.table))
args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 2) stop("usage: Rscript 01_sample.R <data_dir> <out_dir> [<treated_dir>]")
here <- dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))
source(file.path(here, "00_switches.R"))
sw <- get_sw()
data_dir <- args[1]; out_dir <- args[2]
treated_dir <- if (length(args) >= 3) args[3] else here
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

jobs <- read_jobs(data_dir)
fl   <- read_in(file.path(data_dir, "freelancers.csv"), "freelancer_id")

counts <- list()
cnt <- function(step, n) counts[[length(counts) + 1]] <<- data.table(step = step, freelancers = n)

# Treated lists: a phrase is usable only when platform_occupation is filled.
read_treated <- function(f) {
  t <- read_in(file.path(treated_dir, f), "label,paper_page")
  t <- t[!is.na(platform_occupation) & nzchar(platform_occupation)]
  if (nrow(t) == 0) stop(f, ": platform_occupation is empty. The paper gives only phrases; map them to the platform's labels first.")
  unique(t$platform_occupation)
}
treated_text  <- read_treated("treated_text.csv")
treated_image <- read_treated("treated_image.csv")

cnt("freelancers in the freelancer file", uniqueN(fl$freelancer_id))

# Single occupation (6d). A freelancer has one line per occupation held.
lvl <- sw$occ_filter_level
fl[, occ_f := get(paste0("occupation_", lvl))]
nocc <- fl[, .(n = uniqueN(occ_f)), by = freelancer_id]
keep1 <- nocc[n == 1, freelancer_id]
fl <- fl[freelancer_id %in% keep1]
cnt(paste0("single occupation at layer ", lvl), uniqueN(fl$freelancer_id))

# Assign the finest-layer occupation (6d, l3_assign).
fl[, ord := seq_len(.N), by = freelancer_id]
fl[, tr_t := occupation_l3 %in% treated_text]
fl[, tr_i := occupation_l3 %in% treated_image]
f1 <- fl[ord == 1, .(freelancer_id, occ_l3 = occupation_l3, occ_l2 = occupation_l2, country)]
if (sw$l3_assign == "first") {
  f1[, `:=`(treated_text = fl[ord == 1, tr_t], treated_image = fl[ord == 1, tr_i])]
} else {
  a <- fl[, .(treated_text = any(tr_t), treated_image = any(tr_i)), by = freelancer_id]
  f1 <- merge(f1, a, by = "freelancer_id")
}

# Fraud filter (6e).
setorder(jobs, freelancer_id, start_date, job_id)
jobs[, jn := seq_len(.N), by = freelancer_id]
lo <- as.numeric(sw$fraud_lo); hi <- as.numeric(sw$fraud_hi)
fr <- jobs[jn <= 5, {
  e1 <- earnings[1]
  ref <- if (sw$fraud_ref == "others") earnings[-1] else earnings
  if (length(ref) == 0 || (sw$fraud_ref == "others" && .N < 2)) list(bad = FALSE)
  else list(bad = (e1 < lo * mean(ref)) | (e1 > hi * mean(ref)))
}, by = freelancer_id]
bad <- fr[bad == TRUE, freelancer_id]
f1 <- f1[!(freelancer_id %in% bad)]
cnt("after the fraud filter", nrow(f1))

# At least one completed job (6h). Every row of jobs.csv is a completed job with a start date.
if (sw$ever_job == "ever") {
  okj <- unique(jobs$freelancer_id)
} else {
  okj <- unique(jobs[month_of(start_date) >= sw$start_month & month_of(start_date) <= sw$end_month, freelancer_id])
}
f1 <- f1[freelancer_id %in% okj]
cnt(paste0("at least one job (", sw$ever_job, ")"), nrow(f1))

# Text sample: treated = text-treated; image-treated occupations leave the sample (pp. 10 and 11).
# A freelancer flagged under both lists (only possible if a holder maps one label to both) stays, as text-treated.
n_img <- f1[treated_image == TRUE & treated_text == FALSE, .N]
f1 <- f1[!(treated_image == TRUE & treated_text == FALSE)]
cnt("text sample (image-treated left out)", nrow(f1))
cnt("  of which treated", f1[treated_text == TRUE, .N])
cnt("  occupation clusters", uniqueN(f1$occ_l3))

fwrite(f1[, .(freelancer_id, occ_l3, occ_l2, country, treated = as.integer(treated_text))],
       file.path(out_dir, "sample_freelancers.csv"))
fwrite(rbindlist(counts), file.path(out_dir, "sample_counts.csv"))
cat("01_sample done\n")
