*==============================================================================
* 09  Abnormal return volatility around events
*
* For each event, compare the standard deviation of abnormal returns in the
* event window (days -1 to +9) with that in a baseline window before the
* event, using the same frozen day -2 loadings for both.
* A ratio above 1 means returns were more volatile around the event.
*
* Baseline window: the dissertation text says days -32 to -2, but the
* original code used days -31 to -1, which is what reproduces the reported
* numbers. The main tests use -31 to -1; the ratio with -32 to -2 is also
* reported (it is slightly higher, and the conclusion is the same).
*
* Output: $OUT/results/volatility_tests.csv
*==============================================================================

use event_id rel_day ar using "$OUT/data/event_days.dta", clear
gen ar_event = ar if inrange(rel_day,  -1,  9)
gen ar_base  = ar if inrange(rel_day, -31, -1)
gen ar_text  = ar if inrange(rel_day, -32, -2)
collapse (sd) sd_event = ar_event sd_base = ar_base sd_text = ar_text      ///
    (count) n_base = ar_base, by(event_id)
gen vol_ratio      = sd_event / sd_base
gen vol_ratio_text = sd_event / sd_text
* Keep events with at least 25 usable baseline days (4 events have fewer).
keep if !missing(vol_ratio) & n_base >= 25
display "Events with a volatility ratio: " _N

merge 1:1 event_id using "$OUT/data/events.dta", keepusing(direction std_esg_disg) ///
    keep(master match) nogen
merge 1:1 event_id using "$OUT/data/events_io.dta", keepusing(high_constrained) ///
    keep(master match) nogen
save "$OUT/data/events_volatility.dta", replace

tempname h
postfile `h' str24 test n estimate t p using "$OUT/results/volatility_tests.dta", replace
ttest vol_ratio == 1
post `h' ("volatility_ratio_vs_1") (r(N_1)) (r(mu_1)) (r(t)) (r(p))
ttest vol_ratio_text == 1
post `h' ("ratio_baseline_m32_m2") (r(N_1)) (r(mu_1)) (r(t)) (r(p))
regress vol_ratio std_esg_disg
matrix T = r(table)
post `h' ("h2_slope_std_esg_disg") (e(N)) (T[1,1]) (T[3,1]) (T[4,1])
ttest vol_ratio, by(high_constrained)
post `h' ("h3_low_minus_high") (r(N_1) + r(N_2)) (r(mu_1) - r(mu_2)) (r(t)) (r(p))
forvalues d = 1/2 {
    ttest vol_ratio == 1 if direction == `d'
    post `h' ("direction`d'_vs_1") (r(N_1)) (r(mu_1)) (r(t)) (r(p))
}
ttest vol_ratio, by(direction)
post `h' ("dir1_minus_dir2") (r(N_1) + r(N_2)) (r(mu_1) - r(mu_2)) (r(t)) (r(p))
postclose `h'
use "$OUT/results/volatility_tests.dta", clear
list, clean noobs
export delimited using "$OUT/results/volatility_tests.csv", replace
