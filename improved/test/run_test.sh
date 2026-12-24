#!/bin/bash
# Execution test on MADE UP files. Usage: bash test/run_test.sh   (from anywhere)
# Needs Rscript (data.table, fixest) and python3 with numpy. Leaves only test/RESULT.txt: passed or failed, no number.
set -u
T="$(cd "$(dirname "$0")" && pwd)"; C="$T/../code"; O="$T/RESULT.txt"
for v in $(env | sed -n 's/^\(SW_[a-z0-9_]*\)=.*/\1/p'); do unset "$v"; done
clean() { rm -rf "${T:?}/madeup" "${T:?}/run"; }
clean; python3 "$T/make_madeup.py" "$T/madeup" >/dev/null
fail=0; : > "$O"
one() {
  echo "$1" >> "$O"; rm -rf "${T:?}/run"
  { Rscript "$C/01_sample.R" "$T/madeup" "$T/run" "$T/madeup" && Rscript "$C/02_panel.R" "$T/madeup" "$T/run" && Rscript "$C/03_estimate.R" "$T/run"; } >/dev/null 2>"$T/err.txt" \
    || { echo "FAIL the scripts stopped" >> "$O"; grep -v -i warning "$T/err.txt" | head -5; }
  python3 "$T/check.py" "$T/run" "$T/madeup" >> "$O" 2>>"$T/err.txt" || { fail=1; tail -2 "$T/err.txt"; }
}
one "run 1: defaults"
export SW_post_month=2022-12 SW_winsor_scope=by_month SW_panel_rule=from_first_job SW_singletons=singleton SW_l3_assign=any \
       SW_fraud_ref=incl_first SW_score_mode=same_month SW_past_income=mean_to_date SW_prev_jobs_form=raw SW_income_months=income_positive SW_ever_job=in_window
one "run 2: the alternative of every choice, filter level at its default"
export SW_occ_filter_level=l3
one "run 3: the alternative of every choice"
if SW_score_mode=typo Rscript "$C/02_panel.R" "$T/madeup" "$T/run" >/dev/null 2>&1; then echo "FAIL an unknown switch value stops the run" >> "$O"; else echo "PASS an unknown switch value stops the run" >> "$O"; fi
if Rscript "$C/01_sample.R" "$T/madeup" "$T/run" >/dev/null 2>&1; then echo "FAIL empty treated lists stop the run" >> "$O"; else echo "PASS empty treated lists stop the run" >> "$O"; fi
clean; rm -f "$T/err.txt"        # no number from made-up files stays on disk
if grep -q FAIL "$O" || [ $fail -ne 0 ]; then echo "OVERALL: failed" >> "$O"; else echo "OVERALL: passed" >> "$O"; fi
cat "$O"
