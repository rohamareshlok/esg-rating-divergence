*==============================================================================
* 10  Figures
*
* Output: $OUT/figures/fig1_divergence_histogram.png
*         $OUT/figures/fig2_events_by_year.png
*         $OUT/figures/fig3_aar_by_day.png
*         $OUT/figures/fig4_car_distribution.png
*         $OUT/figures/fig5_volume_by_day.png
*==============================================================================

set scheme stcolor
local bar "fcolor(stc1) lcolor(white) lwidth(vthin)"

*---- Figure 1: distribution of ESG_DISG -------------------------------------
use esg_disg using "$OUT/data/firm_months.dta", clear
histogram esg_disg, width(0.02) start(0) `bar'                            ///
    xtitle("ESG rating divergence (|MSCI percentile - Refinitiv percentile|)") ///
    ytitle("Density") xlabel(0(0.2)1)                                     ///
    note("239,132 firm-months rated by both providers, 2015-2024")
graph export "$OUT/figures/fig1_divergence_histogram.png", width(1400) replace

*---- Figure 2: share of firm-months with an opposing-direction rating -------
import delimited using "$OUT/results/table3_events_by_year.csv", clear
gen pct = 100 * share_of_firm_months
graph bar pct, over(year) bar(1, fcolor(stc1) lcolor(white))              ///
    blabel(bar, format(%4.1f)) ylabel(0(3)18)                             ///
    ytitle("Firm-months with an opposing rating (%)")                     ///
    note("Share of each year's matched firm-months that are opposing-direction events")
graph export "$OUT/figures/fig2_events_by_year.png", width(1400) replace

*---- Figure 3: average abnormal return by day -------------------------------
import delimited using "$OUT/results/table4_aar_by_day.csv", clear
gen aar_pct = 100 * aar
twoway bar aar_pct rel_day, barwidth(0.7) `bar'                           ///
    , yline(0, lcolor(gs8)) xline(0, lpattern(dash) lcolor(gs8))          ///
      xlabel(-2(1)9) ytitle("Average abnormal return (%)")                ///
      xtitle("Trading day relative to the event")                         ///
      note("32,757 events. Fama-French three-factor model, loadings frozen at day -2.")
graph export "$OUT/figures/fig3_aar_by_day.png", width(1400) replace

*---- Figure 4: distribution of event CARs -----------------------------------
use car using "$OUT/data/events.dta", clear
gen car_pct = 100 * car
quietly count if inrange(car, -0.4, 0.3)
local shown = r(N)
local shown_txt : display %9.0fc `shown'
local shown_txt = strtrim("`shown_txt'")
quietly count
local share : display %4.1f 100 * `shown' / r(N)
histogram car_pct if inrange(car, -0.4, 0.3), width(2) `bar'              ///
    xtitle("Cumulative abnormal return, days -2 to +9 (%)")               ///
    ytitle("Density") xline(0, lcolor(gs8))                               ///
    note("`shown_txt' of 32,757 events (`share'%) shown: CARs between -40% and +30%.")
graph export "$OUT/figures/fig4_car_distribution.png", width(1400) replace

*---- Figure 5: abnormal trading volume by day -------------------------------
import delimited using "$OUT/results/table7_volume_by_day.csv", clear
gen above_pct = 100 * (mean_ratio - 1)
twoway bar above_pct rel_day, barwidth(0.7) `bar'                         ///
    , yline(0, lcolor(gs8)) xline(0, lpattern(dash) lcolor(gs8))          ///
      xlabel(-2(1)9) ytitle("Volume above its 30-day normal (%)")         ///
      xtitle("Trading day relative to the event")                         ///
      note("32,976 events. Normal volume = rolling 30-day average as of day -2.")
graph export "$OUT/figures/fig5_volume_by_day.png", width(1400) replace
