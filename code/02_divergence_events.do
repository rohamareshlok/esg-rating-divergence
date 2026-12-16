*==============================================================================
* 02  Rating divergence (ESG_DISG) and opposing-direction events
*
* Output: $OUT/data/firm_months.dta   matched sample with divergence measures
*         $OUT/results/table1_summary.csv, table2_correlations.csv,
*         table3_events_by_year.csv
*==============================================================================

use "$OUT/data/panel_monthly.dta", clear

*---- 1. Matched sample: firm-months rated by both providers -----------------
keep if !missing(esg_msci) & !missing(esg_refinitiv)
display "Matched firm-months: " _N

*---- 2. Within-month percentile ranks ---------------------------------------
* MSCI (0-10) and Refinitiv (0-100) use different scales, so each score is
* turned into its rank among all firms rated that month, divided by the
* number of firms (ties get their average rank).
bysort ym: egen n_firms = count(esg_msci)
egen rank_msci      = rank(esg_msci),      by(ym)
egen rank_refinitiv = rank(esg_refinitiv), by(ym)
gen pct_msci      = rank_msci / n_firms
gen pct_refinitiv = rank_refinitiv / n_firms
drop rank_msci rank_refinitiv

*---- 3. Divergence: ESG_DISG = |pct_MSCI - pct_Refinitiv| -------------------
gen esg_disg = abs(pct_msci - pct_refinitiv)
quietly summarize esg_disg
gen std_esg_disg = (esg_disg - r(mean)) / r(sd)

*---- 4. Terciles and opposing-direction events ------------------------------
* Bottom tercile: rank below 1/3. Top tercile: rank above 2/3.
* (The ranks are stored as float, so the cut-offs are too.)
foreach p in msci refinitiv {
    gen `p'_tercile = cond(pct_`p' < float(1/3), 1,                     ///
                      cond(pct_`p' <= float(2/3), 2, 3))
}
* An event is a firm-month where one provider puts the firm in its top
* tercile and the other puts it in its bottom tercile.
gen opposing_event = (msci_tercile == 1 & refinitiv_tercile == 3) |    ///
                     (msci_tercile == 3 & refinitiv_tercile == 1)
* Direction 1: MSCI favourable, Refinitiv unfavourable. Direction 2: reverse.
gen direction = 1 if opposing_event & msci_tercile == 3
replace direction = 2 if opposing_event & msci_tercile == 1
label define dir 1 "MSCI high, Refinitiv low" 2 "Refinitiv high, MSCI low"
label values direction dir
gen year = year(dofm(ym))

display "Opposing-direction events: "
count if opposing_event
quietly distinct PERMNO if opposing_event
display "  from " r(ndistinct) " firms (PERMNO)"
quietly distinct cusip8 if opposing_event
display "  from " r(ndistinct) " firms (CUSIP)"
tab direction

save "$OUT/data/firm_months.dta", replace

*---- 5. Table 1: summary statistics -----------------------------------------
tempname h
postfile `h' str20 variable n mean sd min median max                   ///
    using "$OUT/results/table1_summary.dta", replace
foreach v in esg_msci esg_refinitiv pct_msci pct_refinitiv esg_disg {
    quietly summarize `v', detail
    post `h' ("`v'") (r(N)) (r(mean)) (r(sd)) (r(min)) (r(p50)) (r(max))
}
postclose `h'
preserve
    use "$OUT/results/table1_summary.dta", clear
    list, clean noobs
    export delimited using "$OUT/results/table1_summary.csv", replace
restore

*---- 6. Table 2: correlations -----------------------------------------------
correlate esg_msci esg_refinitiv pct_msci pct_refinitiv esg_disg
matrix C = r(C)
preserve
    clear
    svmat double C, names(col)
    gen variable = ""
    local names esg_msci esg_refinitiv pct_msci pct_refinitiv esg_disg
    forvalues i = 1/5 {
        replace variable = word("`names'", `i') in `i'
    }
    order variable
    export delimited using "$OUT/results/table2_correlations.csv", replace
restore

*---- 7. Table 3: events by year ---------------------------------------------
* share_of_firm_months = events / all matched firm-months that year.
* share_of_all_events  = events / all 33,165 events. The dissertation's
* Table 3 column "% of firm-months" reports this second share; see README.
preserve
    collapse (sum) events = opposing_event (count) firm_months = esg_disg, by(year)
    gen share_of_firm_months = events / firm_months
    quietly summarize events
    gen share_of_all_events = events / r(sum)
    list, clean noobs
    export delimited using "$OUT/results/table3_events_by_year.csv", replace
restore
