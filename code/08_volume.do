*==============================================================================
* 08  Abnormal trading volume around events
*
* Normal volume : rolling 30-trading-day average daily volume (asreg with
*                 only a constant), taken as of day -2
* Volume ratio  : actual daily volume / normal volume, for days -2 to +9
* Event measure : average ratio over days -1 to +9 (1 = normal trading)
*
* Output: $OUT/results/table7_volume_by_day.csv, volume_tests.csv
*==============================================================================

*---- 1. Daily volume on the same firm-day grid as the returns ---------------
use PERMNO DlyCalDt DlyVol using "$VOL_D", clear
rename DlyCalDt date
duplicates drop PERMNO date, force
merge 1:1 PERMNO date using "$OUT/data/daily_panel.dta", keepusing(obs_seq) ///
    keep(using match) nogen

*---- 2. Rolling 30-day average volume ---------------------------------------
bysort PERMNO (obs_seq): asreg DlyVol, wind(obs_seq 30)
rename _b_cons avg_vol
keep PERMNO obs_seq DlyVol avg_vol
tempfile vol
save `vol'

*---- 3. Normal volume as of day -2, for every event -------------------------
use event_id PERMNO event_seq direction std_esg_disg                     ///
    using "$OUT/data/events_all.dta", clear
gen obs_seq = event_seq - 2
merge 1:1 PERMNO obs_seq using `vol', keepusing(avg_vol) keep(master match) nogen
drop obs_seq
keep if !missing(avg_vol) & avg_vol > 0
display "Events with a volume baseline: " _N
tempfile base
save `base'

*---- 4. Volume ratio for days -2 to +9 --------------------------------------
expand 12
bysort event_id: gen rel_day = _n - 3
gen obs_seq = event_seq + rel_day
merge m:1 PERMNO obs_seq using `vol', keepusing(DlyVol) keep(master match) nogen
gen vol_ratio = DlyVol / avg_vol

* Table 7: average ratio by day, tested against 1
preserve
    tempname g
    postfile `g' rel_day n mean_ratio t p using "$OUT/results/table7_volume_by_day.dta", replace
    forvalues d = -2/9 {
        quietly ttest vol_ratio == 1 if rel_day == `d'
        post `g' (`d') (r(N_1)) (r(mu_1)) (r(t)) (r(p))
    }
    postclose `g'
    use "$OUT/results/table7_volume_by_day.dta", clear
    list, clean noobs
    export delimited using "$OUT/results/table7_volume_by_day.csv", replace
restore

*---- 5. Event-level measure and tests ---------------------------------------
keep if inrange(rel_day, -1, 9)
collapse (mean) mean_abvol = vol_ratio, by(event_id)
merge 1:1 event_id using `base', keepusing(direction std_esg_disg) nogen
merge 1:1 event_id using "$OUT/data/events_io.dta", keepusing(high_constrained) ///
    keep(master match) nogen
save "$OUT/data/events_volume.dta", replace

tempname h
postfile `h' str24 test n estimate t p using "$OUT/results/volume_tests.dta", replace
ttest mean_abvol == 1
post `h' ("volume_ratio_vs_1") (r(N_1)) (r(mu_1)) (r(t)) (r(p))

* As in the original analysis, the H2, H3 and direction tests use the events
* that also have an abnormal return (step 04).
merge 1:1 event_id using "$OUT/data/events.dta", keepusing(car) keep(match) nogen
regress mean_abvol std_esg_disg
matrix T = r(table)
post `h' ("h2_slope_std_esg_disg") (e(N)) (T[1,1]) (T[3,1]) (T[4,1])
ttest mean_abvol, by(high_constrained)
post `h' ("h3_low_minus_high") (r(N_1) + r(N_2)) (r(mu_1) - r(mu_2)) (r(t)) (r(p))
forvalues d = 1/2 {
    ttest mean_abvol == 1 if direction == `d'
    post `h' ("direction`d'_vs_1") (r(N_1)) (r(mu_1)) (r(t)) (r(p))
}
ttest mean_abvol, by(direction)
post `h' ("dir1_minus_dir2") (r(N_1) + r(N_2)) (r(mu_1) - r(mu_2)) (r(t)) (r(p))
postclose `h'
use "$OUT/results/volume_tests.dta", clear
list, clean noobs
export delimited using "$OUT/results/volume_tests.csv", replace
