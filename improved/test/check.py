"""Checks a run on MADE UP files against a second calculation, written apart from the R code: sample, panel and the five
regressions are computed again here from the raw files, under the same switches. Prints only PASS or FAIL, never a number.
Usage: python3 check.py <run_dir> <data_dir>   (reads the SW_ variables that differ from the defaults)"""
import csv, os, sys
from collections import defaultdict
import numpy as np

run, data = sys.argv[1], sys.argv[2]
SW = dict(post_month="2022-11", winsor_scope="all", panel_rule="full", singletons="none", occ_filter_level="l2", l3_assign="first",
          fraud_ref="others", score_mode="cum_prev", past_income="prev_month", prev_jobs_form="ihs", income_months="worked", ever_job="ever")
SW = {k: os.environ.get("SW_" + k, v) for k, v in SW.items()}
bad = 0
def chk(name, ok):
    global bad
    print(("PASS " if ok else "FAIL ") + name); bad += not ok
def rd(p):
    with open(p) as fh: return list(csv.DictReader(l for l in fh if not l.startswith("#")))
def close(a, b): return len(a) == len(b) and np.allclose(np.array(a, float), np.array(b, float), rtol=1e-6, atol=1e-6)

TEXT = {r["platform_occupation"] for r in rd(f"{data}/treated_text.csv")}
IMG = {r["platform_occupation"] for r in rd(f"{data}/treated_image.csv")}
MON = [f"2022-{m:02d}" for m in range(1, 13)] + [f"2023-{m:02d}" for m in range(1, 5)]
def before(m): return f"{int(m[:4]) - 1}-12" if m[5:] == "01" else f"{m[:5]}{int(m[5:]) - 1:02d}"
def dist(a, b): return (int(b[:4]) - int(a[:4])) * 12 + int(b[5:]) - int(a[5:])

# sample
held, jobs = defaultdict(list), defaultdict(list)
for r in rd(f"{data}/freelancers.csv"): held[r["freelancer_id"]].append(r)
for r in rd(f"{data}/jobs.csv"):
    if r["start_date"]:
        jobs[r["freelancer_id"]].append((r["start_date"], r["job_id"], float(r["earnings"] or 0), float(r["feedback_score"]) if r["feedback_score"] else None))
sample = {}
for f, h in held.items():
    j = sorted(jobs.get(f, [])); jobs[f] = j
    if len({x["occupation_" + SW["occ_filter_level"]] for x in h}) > 1 or not j: continue
    e = [x[2] for x in j[:5]]
    ref = e[1:] if SW["fraud_ref"] == "others" else e
    if ref and not 0.05 * np.mean(ref) <= e[0] <= 5 * np.mean(ref) * (1 + 1e-12): continue
    if SW["ever_job"] == "in_window" and not any(MON[0] <= x[0][:7] <= MON[-1] for x in j): continue
    look = [x["occupation_l3"] for x in (h if SW["l3_assign"] == "any" else h[:1])]
    t = bool(TEXT & set(look))
    if IMG & set(look) and not t: continue
    sample[f] = (h[0]["occupation_l3"], int(t))
got = {r["freelancer_id"]: (r["occ_l3"], int(r["treated"])) for r in rd(f"{run}/sample_freelancers.csv")}
chk("sample, occupation and treated flag equal the second calculation", got == sample)

# panel
R = []
for f in sorted(sample):
    j = jobs[f]; m0 = j[0][0][:7]
    for m in MON:
        if SW["panel_rule"] == "from_first_job" and m < m0: continue
        now = [x for x in j if x[0][:7] == m]; past = [x for x in j if x[0][:7] < m]
        sc = [x[3] for x in (past if SW["score_mode"] == "cum_prev" else now) if x[3] is not None]
        if SW["past_income"] == "prev_month": pi = sum(x[2] for x in past if x[0][:7] == before(m))
        else: pi = sum(x[2] for x in past) / dist(m0, m) if past else 0
        R.append((f, m, sample[f][0], len(now), sum(x[2] for x in now), int(m >= SW["post_month"]) * sample[f][1],
                  np.mean(sc) if sc else 0, int(not sc), pi, len(past)))
fid, mon, occ = (np.array([r[k] for r in R]) for k in range(3))
nj, inc, d, score, miss, pinc, prev = (np.array([r[k] for r in R], float) for k in range(3, 10))
P = sorted(rd(f"{run}/panel.csv"), key=lambda r: (r["freelancer_id"], r["month"]))
col = lambda v: [r[v] for r in P]
chk("panel has the same freelancer-months", [(r["freelancer_id"], r["month"]) for r in P] == [r[:2] for r in R])
chk("jobs, income and Post x Treated equal the second calculation", close(col("n_jobs"), nj) and close(col("income"), inc) and close(col("post_treat"), d))
chk("controls equal the second calculation", all(close(col(a), b) for a, b in (("score", score), ("score_missing", miss), ("past_income", pinc), ("prev_jobs", prev))))
def wins(x):
    out = x.copy()
    for g in ([mon == m for m in MON] if SW["winsor_scope"] == "by_month" else [np.ones(len(x), bool)]):
        out[g] = np.minimum(x[g], np.quantile(x[g], 0.99))
    return out
njw, incw = wins(nj), wins(inc)
chk("winsorized outcomes equal the second calculation, and the limit binds", close(col("n_jobs_w"), njw) and close(col("income_w"), incw) and (incw < inc).any() and (njw < nj).any())

# regressions: two-way demeaning, least squares, errors clustered by occupation
def reg(y, X, k):
    n0, drop = k.sum(), k.copy()
    while True:                                       # leave out freelancers seen once, until none is left
        u, c = np.unique(fid[drop], return_counts=True)
        once = drop & np.isin(fid, u[c == 1])
        if not once.any(): break
        drop &= ~once
    if SW["singletons"] == "singleton": k = drop
    Z = np.column_stack([y, X])[k]; a = np.unique(fid[k], return_inverse=True)[1]; b = np.unique(mon[k], return_inverse=True)[1]
    for _ in range(20000):
        old = Z
        for g in (a, b):
            n = np.bincount(g); Z = Z - np.column_stack([np.bincount(g, z) / n for z in Z.T])[g]
        if abs(Z - old).max() < 1e-11: break
    y, X = Z[:, 0], Z[:, 1:]; B = np.linalg.inv(X.T @ X); be = B @ X.T @ y; u = y - X @ be
    c = np.unique(occ[k], return_inverse=True)[1]; G = c.max() + 1; N = len(y); K = X.shape[1] + b.max() + 1
    S = np.column_stack([np.bincount(c, x * u) for x in X.T]); V = B @ S.T @ S @ B
    return be[0], np.sqrt(V[0, 0] * G / (G - 1) * (N - 1) / (N - K)), N, G, n0, drop.sum()
X = np.column_stack([d, score, miss, np.arcsinh(pinc), np.arcsinh(prev) if SW["prev_jobs_form"] == "ihs" else prev])
al, wk = np.ones(len(nj), bool), nj > 0
want = [reg(y, X, k) for y, k in ((np.arcsinh(njw), al), (np.arcsinh(incw), al), (wk * 1.0, al), (np.arcsinh(njw), wk),
                                  (np.arcsinh(incw), wk if SW["income_months"] == "worked" else inc > 0))]
T = rd(f"{run}/table2_panelA.csv")
chk("table has 5 lines, every field filled", len(T) == 5 and all(v not in ("", "NA") for r in T for v in r.values()))
def tab(v): return [r[v] if r[v] not in ("", "NA") else "nan" for r in T]
chk("five coefficients equal the second calculation", close(tab("coefficient"), [w[0] for w in want]))
chk("five clustered standard errors equal the second calculation", close(tab("std_error"), [w[1] for w in want]))
for v, i in (("observations", 2), ("clusters", 3), ("observations_singletons_kept", 4), ("observations_singletons_dropped", 5)):
    chk(v + " equal the second calculation", close(tab(v), [w[i] for w in want]))
sys.exit(1 if bad else 0)
