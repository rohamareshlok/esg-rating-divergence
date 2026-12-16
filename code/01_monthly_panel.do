*==============================================================================
* 01  Monthly panel: CRSP + MSCI + Refinitiv
*
* Output: $OUT/data/panel_monthly.dta
*         one row per firm-month, keyed by 8-digit CUSIP (cusip8) and month (ym)
*==============================================================================

*---- 1. CRSP monthly stock file ---------------------------------------------
* Keep ordinary common shares (ShareType "NS") listed on the NYSE (N),
* NYSE American (A) or Nasdaq (Q), then drop rows that are exact duplicates.
use "$CRSP_M", clear
display "CRSP monthly rows downloaded: " _N
keep if ShareType == "NS" & inlist(PrimaryExch, "N", "A", "Q")
duplicates drop
gen cusip8 = substr(CUSIP, 1, 8)
gen ym = mofd(MthCalDt)
format ym %tm
isid cusip8 ym
display "CRSP monthly rows kept: " _N
save "$OUT/data/crsp_monthly.dta", replace

*---- 2. MSCI ESG Ratings ----------------------------------------------------
* The headline MSCI score is the industry-adjusted score (0-10). Rows without
* an issuer CUSIP cannot be linked to CRSP, so they are dropped.
use "$MSCI", clear
display "MSCI rows downloaded: " _N
drop if missing(issuer_cusip)
rename industry_adjusted_score esg_msci
gen cusip8 = substr(issuer_cusip, 1, 8)
gen ym = mofd(as_of_date)
format ym %tm
isid cusip8 ym
display "MSCI rows kept: " _N

*---- 3. Link MSCI to CRSP ---------------------------------------------------
* Keep the firm-months that appear in both files.
merge 1:1 cusip8 ym using "$OUT/data/crsp_monthly.dta", keep(match) nogen
display "MSCI-CRSP firm-months: " _N
quietly distinct cusip8
display "  distinct CUSIPs: " r(ndistinct)
quietly distinct PERMNO
display "  distinct PERMNOs: " r(ndistinct)
tempfile msci_crsp
save `msci_crsp'

* These lists were used to request the other data (run once):
*   - the CUSIPs go into LSEG Workspace to download the Refinitiv scores;
*   - the PERMNOs go into the WRDS daily CRSP, Compustat and 13F queries.
preserve
    keep cusip8
    duplicates drop
    export delimited using "$OUT/data/cusip_list_for_refinitiv.csv", replace
restore
preserve
    keep PERMNO
    duplicates drop
    export delimited using "$OUT/data/permno_list.csv", replace
restore

*---- 4. Refinitiv ESG Scores ------------------------------------------------
* One row per CUSIP with a score (0-100) for each year. Cells with "NULL" or
* "Unable to resolve all requested identifiers." have no score, so they
* become missing. Refinitiv updates scores once a year, so each year's score
* is used for all 12 months of that year.
import delimited using "$REFIN", clear varnames(1) stringcols(_all)
foreach v of varlist esg_2015-esg_2024 {
    destring `v', replace force
}
display "Refinitiv CUSIPs: " _N
reshape long esg_, i(cusip8) j(year)
rename esg_ esg_refinitiv
expand 12
bysort cusip8 year: gen month = _n
gen ym = ym(year, month)
format ym %tm
keep cusip8 ym esg_refinitiv
isid cusip8 ym
tempfile refinitiv
save `refinitiv'

*---- 5. Add Refinitiv to the MSCI-CRSP panel --------------------------------
use `msci_crsp', clear
merge 1:1 cusip8 ym using `refinitiv', keep(master match) nogen
display "Panel firm-months: " _N
count if !missing(esg_msci) & !missing(esg_refinitiv)
display "  of which rated by both MSCI and Refinitiv: " r(N)
save "$OUT/data/panel_monthly.dta", replace
