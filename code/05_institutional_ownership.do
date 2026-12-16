*==============================================================================
* 05  Norm-constrained institutional ownership (for H3)
*
* Thomson Reuters 13F manager types: 1 banks, 2 insurance companies,
* 3 investment companies, 4 independent investment advisers, 5 others
* (pension funds, endowments). Types 1, 2 and 5 are "norm-constrained".
*
* pct_constrained = shares held by norm-constrained managers
*                   / shares held by all 13F managers with a type record
*
* Output: $OUT/data/io_quarterly.dta    one row per CUSIP and 13F report date
*         $OUT/data/events_io.dta       events matched to their latest 13F
*==============================================================================

*---- 1. Each manager's type: the most recent record for each manager ---------
* A manager whose latest record has no type code is counted as not
* constrained, as in the original analysis.
use mgrno rdate typecode using "$TR_TYPE", clear
bysort mgrno (rdate): keep if _n == _N
keep mgrno typecode
tempfile types
save `types'

*---- 2. Holdings: shares held by constrained and other managers -------------
* (Written to keep memory use low: the holdings file has 38 million rows.)
use "$TR_HOLD", clear
display "13F holding rows: " _N
merge m:1 mgrno using `types', keep(match) nogen
gen byte constrained = inlist(typecode, 1, 2, 5)
drop mgrno typecode
collapse (sum) shares, by(cusip fdate constrained)
reshape wide shares, i(cusip fdate) j(constrained)
rename (shares0 shares1) (shares_unconstrained shares_constrained)
foreach v in shares_unconstrained shares_constrained {
    replace `v' = 0 if missing(`v')
}
rename cusip cusip8
gen double total_io_shares = shares_constrained + shares_unconstrained
gen pct_constrained = shares_constrained / total_io_shares
display "CUSIP-quarters: " _N
save "$OUT/data/io_quarterly.dta", replace

*---- 3. Match each event to the latest 13F report within 100 days before it --
use event_id cusip8 event_date car std_esg_disg direction                 ///
    using "$OUT/data/events.dta", clear
joinby cusip8 using "$OUT/data/io_quarterly.dta"
gen days_gap = event_date - fdate
keep if days_gap > 0 & days_gap <= 100
bysort event_id (days_gap): keep if _n == 1
display "Events matched to 13F data: " _N
summarize pct_constrained, detail

* High-constrained: above-median share among the matched events
gen high_constrained = pct_constrained > r(p50)
tab high_constrained
keep event_id fdate days_gap pct_constrained high_constrained
save "$OUT/data/events_io.dta", replace
