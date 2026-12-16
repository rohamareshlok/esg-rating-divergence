*==============================================================================
* 07  Portfolio sort on divergence (robustness check)
*
* Each month, firms are split into terciles of ESG_DISG and an equal-weighted
* return is computed for each tercile. The long-short portfolio is the high
* tercile minus the low tercile. Its Fama-French three-factor alpha tests
* whether divergence carries a return premium.
*
* As in the original analysis, the portfolio return is the return of the same
* month in which divergence is measured (see README: this is a contemporaneous
* association, not a strategy an investor could have traded).
*
* Output: $OUT/results/table6_portfolios.csv, portfolio_alpha.csv
*==============================================================================

*---- 1. Monthly Fama-French factors, compounded from the daily factors -------
use date mktrf smb hml rf using "$FF_D", clear
gen ym = mofd(date)
foreach f in mktrf smb hml rf {
    gen double l_`f' = ln(1 + `f')
}
collapse (sum) l_*, by(ym)
foreach f in mktrf smb hml rf {
    gen `f'_m = exp(l_`f') - 1
}
keep ym mktrf_m smb_m hml_m rf_m
tempfile ffm
save `ffm'

*---- 2. Divergence terciles each month --------------------------------------
use ym esg_disg MthRet using "$OUT/data/firm_months.dta", clear
bysort ym: egen n = count(esg_disg)
egen r = rank(esg_disg), by(ym)
gen pct_disg = r / n
gen disg_tercile = cond(pct_disg < float(1/3), 1,                        ///
                   cond(pct_disg <= float(2/3), 2, 3))

*---- 3. Equal-weighted tercile returns --------------------------------------
collapse (mean) ret = MthRet, by(ym disg_tercile)
reshape wide ret, i(ym) j(disg_tercile)
rename (ret1 ret2 ret3) (ret_low_disg ret_mid_disg ret_high_disg)
gen long_short_ret = ret_high_disg - ret_low_disg
merge 1:1 ym using `ffm', keep(master match) nogen
format ym %tm

tempname h
postfile `h' str16 portfolio months mean sd using "$OUT/results/table6_portfolios.dta", replace
foreach p in low_disg mid_disg high_disg {
    quietly summarize ret_`p'
    post `h' ("`p'") (r(N)) (r(mean)) (r(sd))
}
quietly summarize long_short_ret
post `h' ("long_short") (r(N)) (r(mean)) (r(sd))
postclose `h'
preserve
    use "$OUT/results/table6_portfolios.dta", clear
    list, clean noobs
    export delimited using "$OUT/results/table6_portfolios.csv", replace
restore

*---- 4. Fama-French three-factor alpha of the long-short portfolio ----------
regress long_short_ret mktrf_m smb_m hml_m
matrix T = r(table)
preserve
    clear
    set obs 4
    gen term = ""
    gen coef = .
    gen t = .
    gen p = .
    local names mktrf_m smb_m hml_m _cons
    forvalues j = 1/4 {
        replace term = word("`names'", `j') in `j'
        replace coef = T[1,`j'] in `j'
        replace t    = T[3,`j'] in `j'
        replace p    = T[4,`j'] in `j'
    }
    gen n  = e(N)
    gen r2 = e(r2)
    list, clean noobs
    export delimited using "$OUT/results/portfolio_alpha.csv", replace
restore
