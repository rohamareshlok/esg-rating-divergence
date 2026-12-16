*==============================================================================
* 06  Firm controls, industry groups and cross-sectional regressions (H2, H3)
*
* Controls : firm size  = log(total assets)
*            leverage   = (long-term debt + debt in current liabilities)
*                         / total assets
*            from the latest fiscal year-end before the event date
* Industry : Fama-French 12 industries from the Compustat SIC code
*
* Output: $OUT/data/events_regression.dta
*         $OUT/results/table5_regressions.csv  (every model's coefficients)
*
* Note: two parts of this step differ from the submitted dissertation, which
* had two errors that this reconstruction found (see README):
*   1. In the original, the 13F file and the Compustat file both had a date
*      called report_date. When they were joined, the 13F date was kept, so
*      the "latest fiscal year-end before the event" rule was never applied
*      and each event got an arbitrary fiscal year of its firm's data.
*      Here the rule is applied to the Compustat date, as described.
*   2. The original put SIC 2830-2839 (drugs) in Chemicals and 2850-2879 in
*      Manufacturing. Here the standard Fama-French 12 definitions are used.
*==============================================================================

*---- 1. Compustat controls --------------------------------------------------
use LPERMNO datadate at dltt dlc using "$CCM", clear
rename LPERMNO PERMNO
gen leverage = (dltt + dlc) / at
gen log_at   = ln(at)
keep PERMNO datadate leverage log_at
tempfile controls
save `controls'

*---- 2. Fama-French 12 industries -------------------------------------------
* Each firm's SIC code from its most recent Compustat record, mapped with
* the standard Fama-French 12-industry definitions (Ken French's website).
use LPERMNO fyear datadate sic using "$CCM_SIC", clear
rename LPERMNO PERMNO
capture confirm string variable sic
if !_rc destring sic, replace force
drop if missing(sic)
bysort PERMNO (fyear datadate): keep if _n == _N
gen ff12 = 12
replace ff12 = 1  if inrange(sic,100,999)   | inrange(sic,2000,2399) | ///
                     inrange(sic,2700,2749) | inrange(sic,2770,2799) | ///
                     inrange(sic,3100,3199) | inrange(sic,3940,3989)
replace ff12 = 2  if inrange(sic,2500,2519) | inrange(sic,2590,2599) | ///
                     inrange(sic,3630,3659) | inrange(sic,3710,3711) | ///
                     sic == 3714 | sic == 3716 | inrange(sic,3750,3751) | ///
                     sic == 3792 | inrange(sic,3900,3939) | inrange(sic,3990,3999)
replace ff12 = 3  if inrange(sic,2520,2589) | inrange(sic,2600,2699) | ///
                     inrange(sic,2750,2769) | inrange(sic,3000,3099) | ///
                     inrange(sic,3200,3569) | inrange(sic,3580,3629) | ///
                     inrange(sic,3700,3709) | inrange(sic,3712,3713) | ///
                     sic == 3715 | inrange(sic,3717,3749) |              ///
                     inrange(sic,3752,3791) | inrange(sic,3793,3799) |   ///
                     inrange(sic,3830,3839) | inrange(sic,3860,3899)
replace ff12 = 4  if inrange(sic,1200,1399) | inrange(sic,2900,2999)
replace ff12 = 5  if inrange(sic,2800,2829) | inrange(sic,2840,2899)
replace ff12 = 6  if inrange(sic,3570,3579) | inrange(sic,3660,3692) | ///
                     inrange(sic,3694,3699) | inrange(sic,3810,3829) | ///
                     inrange(sic,7370,7379)
replace ff12 = 7  if inrange(sic,4800,4899)
replace ff12 = 8  if inrange(sic,4900,4949)
replace ff12 = 9  if inrange(sic,5000,5999) | inrange(sic,7200,7299) | ///
                     inrange(sic,7600,7699)
replace ff12 = 10 if inrange(sic,2830,2839) | sic == 3693 |              ///
                     inrange(sic,3840,3859) | inrange(sic,8000,8099)
replace ff12 = 11 if inrange(sic,6000,6999)
label define ff12 1 "NoDur" 2 "Durbl" 3 "Manuf" 4 "Enrgy" 5 "Chems"      ///
    6 "BusEq" 7 "Telcm" 8 "Utils" 9 "Shops" 10 "Hlth" 11 "Money" 12 "Other"
label values ff12 ff12
keep PERMNO sic ff12
tempfile industry
save `industry'

*---- 3. Build the regression file -------------------------------------------
use event_id PERMNO event_date car std_esg_disg direction                 ///
    using "$OUT/data/events.dta", clear
merge 1:1 event_id using "$OUT/data/events_io.dta", keep(master match) nogen

* Latest fiscal year-end before the event (only for events with 13F data,
* as in the original analysis)
preserve
    keep if !missing(high_constrained)
    keep event_id PERMNO event_date
    joinby PERMNO using `controls'
    keep if datadate < event_date
    bysort event_id (datadate): keep if _n == _N
    keep event_id datadate leverage log_at
    tempfile matched
    save `matched'
restore
merge 1:1 event_id using `matched', keep(master match) nogen
merge m:1 PERMNO using `industry', keep(master match) nogen
gen event_year = year(event_date)
count if !missing(datadate)
display "Events matched to a fiscal year-end: " r(N)
save "$OUT/data/events_regression.dta", replace

*---- 4. Regressions ---------------------------------------------------------
capture program drop post_reg
program define post_reg
    args h model
    matrix T = r(table)
    local names : colfullnames T
    forvalues j = 1/`=colsof(T)' {
        local nm : word `j' of `names'
        post `h' ("`model'") ("`nm'") (T[1,`j']) (T[2,`j']) (T[3,`j'])   ///
                 (T[4,`j']) (e(N)) (e(r2))
    }
end

tempname h
postfile `h' str24 model str40 term coef se t p n r2                     ///
    using "$OUT/results/table5_regressions.dta", replace

* H2: does the CAR grow with the size of the disagreement?
regress car std_esg_disg
post_reg `h' "h2_no_controls"

* H3: does it differ with norm-constrained ownership?
ttest car, by(high_constrained)
regress car c.std_esg_disg##i.high_constrained
post_reg `h' "h3_no_controls"

* With firm size and leverage
regress car std_esg_disg log_at leverage
post_reg `h' "h2_controls"
regress car c.std_esg_disg##i.high_constrained log_at leverage
post_reg `h' "h3_controls"

* With controls plus year and industry fixed effects
regress car std_esg_disg log_at leverage i.event_year i.ff12
post_reg `h' "h2_controls_fe"

postclose `h'
use "$OUT/results/table5_regressions.dta", clear
format coef se %10.5f
list model term coef t p n r2 if !missing(se), clean noobs
export delimited using "$OUT/results/table5_regressions.csv", replace
