*==============================================================================
* Do ESG rating disagreements move stock prices?
* MSCI vs Refinitiv, U.S. listed firms, 2015-2024
*
* MASTER FILE: runs the whole analysis, from the raw data downloads to the
* tables and figures reported in the dissertation.
*
* Author : Shlok Rohamare, MSc Finance Analytics, King's College London
* Stata  : StataNow/MP 19.5 (should also run on Stata 17 or later)
* Needs  : asreg, distinct  (ssc install asreg; ssc install distinct)
*
* About this code
*   The original analysis was run interactively in Stata in summer 2026. These
*   do-files are a clean reconstruction of it, written after the dissertation
*   was submitted. Each step was checked against the intermediate data files
*   saved during the original analysis; README.md lists what was compared.
*
* Data
*   The raw data come from licensed databases (CRSP, Compustat, Thomson
*   Reuters 13F and MSCI ESG Ratings via WRDS; Refinitiv ESG Scores via LSEG
*   Workspace). They cannot be shared, so they are not in this repository.
*   README.md describes each download so the files can be rebuilt by anyone
*   with access.
*==============================================================================

version 19
clear all
set more off
set varabbrev off

*---- 1. Folders: change these to match your computer ------------------------
global RAW  "C:/Dissertation/Dissertation/Data"   // raw downloads (not shared)
global OUT  "C:/Dissertation/Rebuild"              // everything this code writes
global CODE "`c(pwd)'"                             // run this file from /code

*---- 2. Raw input files -----------------------------------------------------
* WRDS names downloads with random letters; the comments say what each one is.
global CRSP_M   "$RAW/crsp_monthly_2015_2024.dta" // CRSP monthly stock file
global MSCI     "$RAW/msci_esg_ratings.dta"       // MSCI ESG Ratings, monthly
global REFIN    "$RAW/refinitiv_esg_raw.csv.csv"  // LSEG: TR.TRESGScore, 2015-24
global CRSP_D   "$RAW/arltkq6ni9ybs1zl.dta"       // CRSP daily stock file
global VOL_D    "$RAW/hgkfaamelvlouzws.dta"       // CRSP daily trading volume
global FF_D     "$RAW/wzv78oyjlcizdsdh.dta"       // Fama-French daily factors
global TR_TYPE  "$RAW/xsob1dkezf8eqqse.dta"       // 13F manager types (s34 type 1)
global TR_HOLD  "$RAW/cc5sjl4oahe1qdqn.dta"       // 13F stock holdings (s34 type 3)
global CCM      "$RAW/ouu9aqgnhl68xf3o.dta"       // Compustat annual, via CCM
global CCM_SIC  "$RAW/ffufp7esvyrrz7up.dta"       // Compustat SIC codes, via CCM

*---- 3. Output folders ------------------------------------------------------
foreach d in "" "/data" "/results" "/figures" "/logs" {
    capture mkdir "$OUT`d'"
}

*---- 4. Run each step in order ----------------------------------------------
* Each file saves its data in $OUT/data, so a step can be re-run on its own
* once the steps before it have been run.
local steps 01_monthly_panel 02_divergence_events 03_daily_betas      ///
            04_event_study 05_institutional_ownership                 ///
            06_controls_regressions 07_portfolio_sort 08_volume       ///
            09_volatility 10_figures

foreach s of local steps {
    capture log close steplog
    log using "$OUT/logs/`s'.log", replace text name(steplog)
    display as text _n "==== Running `s' ====" _n
    do "$CODE/`s'.do"
    log close steplog
}

display as result _n "All steps finished. Results are in $OUT/results."
