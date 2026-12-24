"""Builds MADE UP files for an execution test only. No result from them is ever reported. Usage: python3 make_madeup.py <out_dir>"""
import csv, random, sys, os, datetime
random.seed(7)
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
HDR = "# MADE UP, FOR EXECUTION ONLY\n"
# 4 industries, 12 occupations: 3 per industry; layer two = two sub-industries per industry (occupation 1-2 and 3).
occs = []
for i in range(1, 13):
    ind = (i - 1) // 3 + 1
    sub = f"MU-Sub-{ind}{'a' if (i - 1) % 3 < 2 else 'b'}"
    occs.append((f"MU-Ind-{ind}", sub, f"MU-Occ-{i:02d}"))
fl_rows, job_rows = [], []
jid = 0
for f in range(1, 201):
    fid = f"F{f:04d}"
    o = occs[(f - 1) % 12]
    fl_rows.append((fid, *o, "US" if random.random() < 0.2 else "XX"))
    if f % 40 == 0:          # holds a second occupation in the same layer-two occupation
        o2 = [x for x in occs if x[1] == o[1] and x[2] != o[2]]
        if o2: fl_rows.append((fid, *o2[0], "XX"))
    if f % 50 == 1:          # holds a second occupation in another layer-two occupation (dropped by the single-occupation filter)
        fl_rows.append((fid, *occs[(f + 5) % 12], "XX"))
    if f % 24 == 5:          # an untreated occupation listed first, a treated one second, same layer two (switch l3_assign)
        fl_rows.append((fid, *occs[3], "XX"))
    njobs = random.choice([0, 1, 2, 4, 6, 9, 12, 25, 60]) if f > 3 else 6
    if f % 53 == 0: njobs = 0   # no job: not in the jobs file
    start = datetime.date(2020, 1, 1)
    days = (datetime.date(2023, 4, 30) - start).days
    ds = sorted(random.randrange(days) for _ in range(njobs))
    for k, d in enumerate(ds):
        earn = round(random.lognormvariate(5, 1), 2)
        if f % 29 == 0 and k == 0: earn = 0.5          # first job tiny: fails the fraud filter
        if random.random() < 0.05: earn = 0.0 if random.random() < 0.5 else ""   # a job with no earnings
        score = "" if random.random() < 0.2 else round(random.uniform(3, 5), 1)
        jid += 1
        job_rows.append((fid, f"J{jid:06d}", str(start + datetime.timedelta(days=d)), earn, score))
fl_rows.append(("F9001", *occs[2], "XX"))      # its only job has no start date: not in the sample
job_rows.append(("F9001", "J900001", "", 50.0, ""))
job_rows.append(("F0001", "J900002", "", 9999.0, 1.0))   # a job with no start date must not count as a first job
# planted effect: in treated occupations 01 and 04 drop half of the jobs from December 2022 on
tr = {"MU-Occ-01", "MU-Occ-04"}
occ_of = {r[0]: r[3] for r in reversed(fl_rows)}      # the first occupation listed
job_rows = [j for j in job_rows if not (occ_of[j[0]] in tr and j[2] >= "2022-12-01" and random.random() < 0.5)]
for name, hdr, rows in (("freelancers.csv", ["freelancer_id", "occupation_l1", "occupation_l2", "occupation_l3", "country"], fl_rows),
                        ("jobs.csv", ["freelancer_id", "job_id", "start_date", "earnings", "feedback_score"], job_rows)):
    with open(os.path.join(out, name), "w", newline="") as fh:
        fh.write(HDR); w = csv.writer(fh); w.writerow(hdr); w.writerows(rows)
for name, labs, ph in (("treated_text.csv", [("made-up text label 1", "MU-Occ-01"), ("made-up text label 2", "MU-Occ-04")], 0),
                       ("treated_image.csv", [("made-up image label", "MU-Occ-07")], 0)):
    with open(os.path.join(out, name), "w") as fh:
        fh.write(HDR + "label,paper_page,platform_occupation\n")
        for l, p in labs: fh.write(f'"{l}",0,{p}\n')
print("made", len(fl_rows), "freelancer lines,", len(job_rows), "job lines")
