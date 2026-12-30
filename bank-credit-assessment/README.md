# Bank Counterparty Credit Assessment: Macquarie Bank vs Commonwealth Bank (FY2025, R)

A counterparty credit review of two Australian banks, written up as a two-page credit memo (`James_Nguyen_Bank_Credit_Memo.pdf`).

## What it does

1. **Financial position:** compares CET1, leverage, LCR, NSFR, impaired loans, impairment expense and ratings for CBA (30 June 2025) and Macquarie Bank (MBL, 31 March 2025) from their Pillar 3 disclosures and annual results.
2. **Merton structural model** (`bank_credit_assessment.R`): treats equity as a call option on the bank's assets, with total liabilities as the default point and a one-year horizon, and solves for asset value and asset volatility. MBL is unlisted, so the model uses its listed parent, Macquarie Group (ASX: MQG).
3. **Sensitivity:** recalculates default probability with equity volatility at 22%, 30% and 40%.
4. **Property downturn stress test:** one-off credit losses of 1% or 2% of gross loans, taxed at 30%, taken straight off CET1 capital with RWA held constant.

## Key results (from the memo)

| | CBA | MQG (for MBL) |
|---|---|---|
| Distance to default | 5.0 | 4.3 |
| 1-year PD (Merton) | ~0.00002% | ~0.0007% |
| PD if equity volatility rises to 40% | ~0.31% | ~0.37% |
| CET1 now → after 2% loss | 12.3% → 9.4% | 12.8% → 11.1% |

- The model ranks CBA ahead of Macquarie, matching the S&P ratings (AA- vs A+), but its absolute PDs are far below what those ratings imply: a known weakness of the basic Merton model for banks.
- CBA's capital is more exposed to a property downturn because its loans are about twice its RWA.
- Internal ratings: CBA 1 (AA- equivalent), MBL 2 (A+ equivalent).

## Run it

```bash
Rscript bank_credit_assessment.R
```

Base R only. To recalculate equity volatility from daily prices, save CSVs of daily closes for CBA.AX and MQG.AX (columns `Date, Close`) and set `use_prices <- TRUE`.

## Data sources

CBA 2025 Full Year Basel III Pillar 3 Disclosure and FY25 Profit Announcement; KPMG Major Australian Banks FY25; MBL Basel III Pillar 3 Disclosures (31 March 2025); Macquarie Group FY25 result announcement and annual report; S&P, Moody's and Fitch reports on each bank's investor website.

## Limitations

Different balance dates; equity volatilities are estimates; MQG's share price mixes in the non-bank group; the stress test is one-factor and ignores changes in RWA, provisions and profits. Personal learning project, not investment advice.
