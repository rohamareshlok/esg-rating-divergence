# Do ESG rating disagreements move stock prices?

**MSCI vs Refinitiv, U.S. listed firms, 2015–2024**
MSc Finance Analytics dissertation, King's College London (2026) · Shlok Rohamare · Stata

**[Read the full dissertation (PDF, 42 pages)](Shlok_Rohamare_MSc_Dissertation.pdf)**

ESG (environmental, social and governance) ratings from different providers often disagree. This project asks what happens in the U.S. stock market when two major providers, MSCI and Refinitiv (LSEG), put the same firm at opposite ends of their rating distributions in the same month.

## Key findings

| What was measured | Result | |
|---|---|---|
| **Price:** cumulative abnormal return, days −2 to +9 | −0.015% (t = −0.25, p = 0.80) | No price reaction |
| **Trading volume:** average over days −1 to +9 vs the firm's normal | +7.7% (t = 20.05) | Clear rise |
| **Return volatility:** event window vs the weeks before | +24.5% (t = 55.4) | Clear rise |
| Volume when MSCI rates the firm higher / when Refinitiv does | +11.1% / +4.8% | Larger when MSCI is the favourable rater |
| Volatility when MSCI rates the firm higher / when Refinitiv does | +28.1% / +21.3% | Same pattern |

**33,165 opposing-rating events** from 1,534 firms, of which 32,757 have enough trading history for abnormal returns. Abnormal returns use the Fama-French three-factor model.

One exception on price: a wider window (days −5 to +20) shows a small negative CAR of −0.22% (t = −2.40). The main window and a narrow one (days −1 to +5) show none.

The interpretation: investors notice the disagreement and trade on it, but they don't agree on which way it points, so prices don't move on average. The price result holds across the size of the disagreement, institutional ownership, the direction of disagreement, firm and industry controls, and a portfolio-sort test.

![Trading volume around events](figures/fig5_volume_by_day.png)

## How it works

| Step | File | What it does |
|---|---|---|
| 1 | `01_monthly_panel.do` | Builds a firm-month panel from CRSP, MSCI and Refinitiv (291,527 firm-months, 4,656 firms) |
| 2 | `02_divergence_events.do` | Ranks both providers' scores within each month, measures divergence as the gap between the two percentile ranks, and flags opposing-direction events: one provider's top third, the other's bottom third (33,165 events) |
| 3 | `03_daily_betas.do` | Estimates rolling 30-day Fama-French three-factor regressions for every firm-day (7.4 million rows, using `asreg`) |
| 4 | `04_event_study.do` | Freezes each firm's factor loadings at day −2 and computes abnormal returns and CARs (cumulative abnormal returns) for three windows, plus a check for overlapping events |
| 5 | `05_institutional_ownership.do` | Splits events by the share of "norm-constrained" institutional owners (banks, insurers and similar, Thomson Reuters 13F types 1, 2 and 5) |
| 6 | `06_controls_regressions.do` | Regresses CARs on divergence with firm size, leverage, year and industry controls |
| 7 | `07_portfolio_sort.do` | Monthly portfolios sorted on divergence, with a Fama-French three-factor alpha |
| 8 | `08_volume.do` | Daily volume against its rolling 30-day average |
| 9 | `09_volatility.do` | Abnormal-return volatility in the event window against the weeks before |
| 10 | `10_figures.do` | Charts |

`00_master.do` runs every step in order and writes a log for each one.

## About this code

The original analysis was run interactively in Stata, and the commands were not saved. This code is a **reconstruction written after the dissertation was submitted** (December 2026), with help from an AI assistant (Claude). It is not the code that was submitted.

To make sure the rebuild does what the original did, each step was checked against the intermediate data files saved during the original analysis:

| Step | Compared with the original | Result |
|---|---|---|
| 1–2 | Panel, percentile ranks, divergence, terciles, events | Identical |
| 3 | All four rolling coefficients on 7,448,333 firm-days | Identical |
| 4 | Event dates, frozen loadings, daily abnormal returns, CARs | Identical (CARs within 0.000005%) |
| 5 | Institutional ownership by quarter, event matching | Identical |
| 7 | Portfolio returns, 120 months | Identical |
| 8 | Volume ratios and all tests | Identical |
| 9 | Volatility ratios and all tests | Identical |
| 6 | Control variables and industries | **Differs on purpose** — see below |

## Corrections found during the rebuild

Rebuilding the code turned up some errors in the submitted analysis. They are corrected in this code or stated openly below. The PDF is the dissertation exactly as submitted, so it still contains them:

1. **Firm controls were matched to the wrong year.** The ownership file and the accounting file both had a date column called `report_date`. When they were merged, the ownership date overwrote the accounting date, so each event got an effectively random fiscal year of its firm's data, anywhere from 9 years before to 9 years after the event. `06_controls_regressions.do` uses the rule the dissertation describes: the latest fiscal year ending before the event. With the correct matching, 30,596 events have accounting data from before the event. Divergence still has no effect on returns: 0.0013 (t = 1.31, p = 0.19), and 0.0011 (t = 1.04, p = 0.30) with year and industry effects. The dissertation reported 0.0013 (t = 1.36) and 0.0010 (t = 1.01), so the conclusion holds.
2. **Drug makers were classed as chemical firms.** The industry mapping put SIC codes 2830–2839 (pharmaceuticals) in Chemicals rather than Healthcare. This code uses the standard Fama-French 12-industry definitions. With the standard definitions and the corrected controls, the Chemicals coefficient reported as significant in the dissertation (t = 2.09) is no longer significant (t = 0.18).
3. **Table 3 mislabelled a column.** The column called "% of firm-months" is really each year's share of all events. The true share of firm-months with an opposing rating *falls* from 15.6% in 2015 to 12.2% in 2024 (figure 2), not rises as the text says.
4. **Firm count in the abstract.** "32,757 events (4,656 firms)" — 4,656 is the size of the whole panel. The events come from 1,534 firms, the figure given in the main text.
5. **The portfolio sort uses same-month returns.** Divergence and returns are measured in the same month, so the test shows whether the two move together, not a strategy an investor could have traded.
6. **Smaller points:**
   - The volatility baseline was days −31 to −1, not −32 to −2 as written. Both are reported; the conclusion is the same (24.5% vs 25.6%).
   - About 1.0% of firm-days had their loadings set to missing by the cleaning rules, not 1.2%.
   - Managers with no type code in the 13F data were counted as unconstrained.
   - The overlapping-events check leaves out 45 events from firms with only one event.

None of these changes the main conclusion: no price reaction, but clearly higher volume and volatility.

## Data

The data come from licensed databases and **are not included**. Anyone with access can rebuild them; `00_master.do` lists the file each step reads.

| Source | Access | Variables |
|---|---|---|
| CRSP monthly stock file (CIZ format) | WRDS | PERMNO, CUSIP, MthCalDt, MthRet, ShareType, PrimaryExch |
| CRSP daily stock file and daily volume | WRDS | PERMNO, DlyCalDt, DlyRet, DlyVol, ShareType, PrimaryExch |
| MSCI ESG Ratings | WRDS | issuer_cusip, as_of_date, industry_adjusted_score |
| Refinitiv ESG Score (`TR.TRESGScore`), 2015–2024 | LSEG Workspace | One row per CUSIP, one column per year |
| Fama-French daily factors | WRDS | date, mktrf, smb, hml, rf |
| Thomson Reuters 13F holdings and manager types | WRDS | cusip, fdate, mgrno, shares; mgrno, rdate, typecode |
| Compustat annual, via the CRSP-Compustat link | WRDS | LPERMNO, datadate, fyear, at, dltt, dlc, sic |

The sample is U.S. ordinary common shares (ShareType "NS") listed on the NYSE, NYSE American or Nasdaq.

## Running it

1. Install Stata 17 or later and the two add-ons: `ssc install asreg` and `ssc install distinct`.
2. Put the raw downloads in one folder and set the two folder paths at the top of `00_master.do`.
3. Run `00_master.do` from the `code` folder. A full run takes about 10 minutes on a laptop with 16 GB of memory.

Results are written as CSV files to `results/` and charts to `figures/`. The versions in this repository come from a full run.

## Repository contents

- `Shlok_Rohamare_MSc_Dissertation.pdf` — the dissertation as submitted
- `code/` — the Stata do-files
- `results/` — every results table as CSV (summary statistics only, no firm-level data)
- `figures/` — the charts
