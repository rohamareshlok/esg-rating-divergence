*==============================================================================
* 03  Daily returns and rolling Fama-French three-factor loadings
*
* For every firm and trading day, estimate
*   excess_ret = a + b1*MKT-RF + b2*SMB + b3*HML + e
* over the last 30 trading days (that day included), using asreg.
*
* Output: $OUT/data/daily_panel.dta   one row per firm-day, with obs_seq
*                                      (the firm's trading-day counter) and
*                                      the cleaned rolling loadings
*==============================================================================

*---- 1. CRSP daily stock file -----------------------------------------------
use PERMNO DlyCalDt ShareType PrimaryExch DlyRet using "$CRSP_D", clear
display "CRSP daily rows downloaded: " _N
keep if ShareType == "NS" & inlist(PrimaryExch, "N", "A", "Q")
display "CRSP daily rows kept: " _N
rename DlyCalDt date

*---- 2. Add the daily Fama-French factors and the risk-free rate -------------
merge m:1 date using "$FF_D", keepusing(mktrf smb hml rf) keep(master match)
assert _merge == 3
drop _merge
gen excess_ret = DlyRet - rf

*---- 3. One row per firm-day ------------------------------------------------
* A few firms appear twice on the same day; keep one row.
duplicates report PERMNO date
duplicates drop PERMNO date, force
display "Firm-days after removing duplicates: " _N

* obs_seq counts each firm's trading days 1, 2, 3, ... so a "30-day window"
* means the firm's last 30 trading days, whatever the calendar dates.
bysort PERMNO (date): gen obs_seq = _n

*---- 4. Rolling 30-day Fama-French regressions ------------------------------
bysort PERMNO (obs_seq): asreg excess_ret mktrf smb hml, wind(obs_seq 30)
summarize _Nobs _b_mktrf _b_smb _b_hml _b_cons

*---- 5. Clean the loadings --------------------------------------------------
* Set a loading to missing when the window has fewer than 20 usable days or
* the loading is implausible (|b| > 10). The intercept is set to missing
* whenever any loading is.
count if !missing(_b_cons)
local before = r(N)
foreach b in mktrf smb hml {
    replace _b_`b' = . if _Nobs < 20 | abs(_b_`b') > 10
}
replace _b_cons = . if _Nobs < 20 | missing(_b_mktrf, _b_smb, _b_hml)
count if !missing(_b_cons)
display "Firm-days with usable loadings: " r(N) " of " `before'           ///
        " (" %4.1f 100*(1 - r(N)/`before') "% set to missing)"

keep PERMNO date obs_seq DlyRet excess_ret mktrf smb hml rf                ///
     _Nobs _b_mktrf _b_smb _b_hml _b_cons
compress
save "$OUT/data/daily_panel.dta", replace
