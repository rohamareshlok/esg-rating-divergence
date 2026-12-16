*==============================================================================
* 04  Event study: abnormal returns around opposing-direction events
*
* Event date  : first trading day of the month in which the event is observed
* Loadings    : the rolling 30-day loadings as of 2 trading days before the
*               event (day -2), held fixed through the event window
* Abnormal return on day t:
*   AR = excess_ret - (a + b1*MKT-RF + b2*SMB + b3*HML)
* Windows     : main (-2,+9); robustness (-1,+5) and (-5,+20)
*
* Output: $OUT/data/events.dta            one row per event with its CARs
*         $OUT/data/event_days.dta        one row per event-day, days -32..+20
*         $OUT/results/table4_aar_by_day.csv, h1_car_tests.csv
*==============================================================================

*---- 1. Event dates: each firm's first trading day of every month ------------
use PERMNO date obs_seq using "$OUT/data/daily_panel.dta", clear
gen ym = mofd(date)
format ym %tm
bysort PERMNO ym (date): keep if _n == 1
rename (date obs_seq) (event_date event_seq)
tempfile first_day
save `first_day'

*---- 2. Event list ----------------------------------------------------------
use PERMNO cusip8 ym direction esg_disg std_esg_disg opposing_event      ///
    if opposing_event using "$OUT/data/firm_months.dta", clear
drop opposing_event
merge 1:1 PERMNO ym using `first_day', keep(match) nogen
sort PERMNO ym
gen event_id = _n
display "Events with an event date: " _N
save "$OUT/data/events_all.dta", replace

*---- 3. Loadings frozen at day -2 -------------------------------------------
gen obs_seq = event_seq - 2
merge 1:1 PERMNO obs_seq using "$OUT/data/daily_panel.dta",              ///
    keepusing(_b_mktrf _b_smb _b_hml _b_cons) keep(master match) nogen
drop obs_seq
* Events whose day -2 window had too few days or implausible loadings drop out.
keep if !missing(_b_mktrf, _b_smb, _b_hml, _b_cons)
display "Events with usable loadings: " _N

*---- 4. Abnormal returns for days -32 to +20 --------------------------------
* Days -32..-2 are used later for the volatility baseline (step 09).
preserve
    expand 53
    bysort event_id: gen rel_day = _n - 33
    gen obs_seq = event_seq + rel_day
    merge m:1 PERMNO obs_seq using "$OUT/data/daily_panel.dta",          ///
        keepusing(excess_ret mktrf smb hml) keep(master match) nogen
    gen predicted_ret = _b_cons + _b_mktrf*mktrf + _b_smb*smb + _b_hml*hml
    gen ar = excess_ret - predicted_ret
    keep event_id PERMNO rel_day obs_seq excess_ret predicted_ret ar
    sort event_id rel_day
    save "$OUT/data/event_days.dta", replace

    * Cumulative abnormal returns (a missing day counts as zero)
    gen ar_main   = ar if inrange(rel_day, -2,  9)
    gen ar_narrow = ar if inrange(rel_day, -1,  5)
    gen ar_wide   = ar if inrange(rel_day, -5, 20)
    collapse (sum) car = ar_main car_narrow = ar_narrow car_wide = ar_wide, by(event_id)
    tempfile cars
    save `cars'
restore
merge 1:1 event_id using `cars', nogen
save "$OUT/data/events.dta", replace

*---- 5. H1: is the average CAR different from zero? -------------------------
tempname h
postfile `h' str24 test n mean t p using "$OUT/results/h1_car_tests.dta", replace
foreach w in car car_narrow car_wide {
    ttest `w' == 0
    post `h' ("`w'") (r(N_1)) (r(mu_1)) (r(t)) (r(p))
}

*---- 6. Direction split -----------------------------------------------------
forvalues d = 1/2 {
    ttest car == 0 if direction == `d'
    post `h' ("car_direction`d'") (r(N_1)) (r(mu_1)) (r(t)) (r(p))
}
ttest car, by(direction)
post `h' ("car_dir1_minus_dir2") (r(N_1) + r(N_2)) (r(mu_1) - r(mu_2)) (r(t)) (r(p))

*---- 7. Confounding check ---------------------------------------------------
* Flag an event if the same firm has another event within 26 trading days.
* (Firms with only one event drop out of this self-join, as in the original.)
preserve
    use event_id PERMNO event_seq using "$OUT/data/events_all.dta", clear
    tempfile ev
    save `ev'
    rename (event_id event_seq) (other_id other_seq)
    joinby PERMNO using `ev'
    drop if other_id == event_id
    gen near = abs(event_seq - other_seq) <= 26
    collapse (max) any_nearby = near, by(event_id)
    tab any_nearby
    tempfile flags
    save `flags'
restore
merge 1:1 event_id using `flags', keep(master match) nogen
ttest car == 0 if any_nearby == 0
post `h' ("car_isolated_events") (r(N_1)) (r(mu_1)) (r(t)) (r(p))
postclose `h'
save "$OUT/data/events.dta", replace

preserve
    use "$OUT/results/h1_car_tests.dta", clear
    list, clean noobs
    export delimited using "$OUT/results/h1_car_tests.csv", replace
restore

*---- 8. Table 4: average abnormal return by day ------------------------------
use event_id rel_day ar if inrange(rel_day, -2, 9) using "$OUT/data/event_days.dta", clear
tempname g
postfile `g' rel_day n aar t p using "$OUT/results/table4_aar_by_day.dta", replace
forvalues d = -2/9 {
    quietly ttest ar == 0 if rel_day == `d'
    post `g' (`d') (r(N_1)) (r(mu_1)) (r(t)) (r(p))
}
postclose `g'
use "$OUT/results/table4_aar_by_day.dta", clear
list, clean noobs
export delimited using "$OUT/results/table4_aar_by_day.csv", replace
