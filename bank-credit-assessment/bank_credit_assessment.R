# Bank Counterparty Credit Assessment: Macquarie Bank vs Commonwealth Bank (FY2025)
# Author: James Nguyen
#
# 1. Merton structural model: estimates each bank's 1-year probability of default (PD)
#    from its equity market value, equity volatility and liabilities.
# 2. Property downturn stress test on CET1 capital.
#
# Data sources (FY2025):
#   CBA  - 2025 Full Year Pillar 3 (30 Jun 2025), FY25 Profit Announcement, KPMG Major Banks FY25
#   MBL  - MBL Basel III Pillar 3 Disclosures, 31 Mar 2025; Macquarie Group FY25 annual report
#   Ratings - S&P / Moody's credit opinions published on each bank's investor website
#
# Note: Macquarie Bank (MBL) is not listed itself, so the Merton model uses its listed
# parent, Macquarie Group (ASX: MQG). Capital and stress-test figures use MBL's own Pillar 3.

# ---------- Optional: estimate equity volatility from daily prices ----------
# Download daily closing prices (e.g. from Yahoo Finance: CBA.AX, MQG.AX) for the 12 months
# to each balance date, save as CSV with columns Date, Close, then set use_prices <- TRUE.
use_prices <- FALSE
annual_vol <- function(file) {
  p <- read.csv(file)
  r <- diff(log(p$Close))
  sd(r) * sqrt(252)
}

# ---------- Inputs (A$ billions) ----------
banks <- data.frame(
  name    = c("CBA", "MQG (for MBL)"),
  E       = c(300.0, 74.947),               # equity market value at balance date
  sigmaE  = c(0.22, 0.25),                  # annualised equity volatility (assumption unless use_prices)
  D       = c(1353.799 - 78.776,            # total liabilities = total assets - total equity
              445.2 - 35.8),
  r       = c(0.0385, 0.0410),              # RBA cash rate at balance date
  stringsAsFactors = FALSE
)
if (use_prices) {
  banks$sigmaE <- c(annual_vol("CBA_prices.csv"), annual_vol("MQG_prices.csv"))
}
T <- 1

# ---------- Merton model ----------
merton <- function(E, sigmaE, D, r, T = 1) {
  eqs <- function(x) {
    V <- x[1]; sV <- x[2]
    d1 <- (log(V / D) + (r + 0.5 * sV^2) * T) / (sV * sqrt(T))
    d2 <- d1 - sV * sqrt(T)
    c(V * pnorm(d1) - D * exp(-r * T) * pnorm(d2) - E,   # equity = call option on assets
      pnorm(d1) * V * sV - sigmaE * E)                   # volatility link
  }
  obj <- function(x) sum(eqs(x)^2)
  start <- c(E + D, sigmaE * E / (E + D))
  fit <- optim(start, obj, method = "L-BFGS-B",
               lower = c(D * 0.5, 1e-4), upper = c((E + D) * 2, 1),
               control = list(factr = 1e-12, maxit = 10000))
  V <- fit$par[1]; sV <- fit$par[2]
  DD <- (log(V / D) + (r - 0.5 * sV^2) * T) / (sV * sqrt(T))
  c(V = V, sigmaV = sV, DD = DD, PD = pnorm(-DD))
}

res <- t(mapply(merton, banks$E, banks$sigmaE, banks$D, banks$r))
out <- cbind(banks, round(res, 6))
out$PD_bp <- out$PD * 1e4
print(out)

# Sensitivity: PD as equity volatility rises (market stress)
for (s in c(0.22, 0.30, 0.40)) {
  cat(sprintf("sigmaE = %.0f%%: CBA PD = %.2e, MQG PD = %.2e\n", s * 100,
              merton(banks$E[1], s, banks$D[1], banks$r[1])["PD"],
              merton(banks$E[2], s, banks$D[2], banks$r[2])["PD"]))
}

# ---------- Property downturn stress test ----------
# Scenario: one-off credit losses of 1% (moderate) or 2% (severe) of gross loans,
# taxed at 30%, deducted from CET1 capital; RWA held constant; no earnings offset (conservative).
cap <- data.frame(
  name  = c("CBA", "MBL"),
  CET1r = c(0.123, 0.128),
  RWA   = c(496.145, 150.958),
  loans = c(1015.883, 181.387)
)
cap$CET1 <- cap$CET1r * cap$RWA
for (lr in c(0.01, 0.02)) {
  loss <- lr * cap$loans * (1 - 0.30)
  cat(sprintf("\nLoss rate %.0f%% of loans\n", lr * 100))
  print(data.frame(bank = cap$name,
                   after_tax_loss_bn = round(loss, 2),
                   CET1_before = paste0(cap$CET1r * 100, "%"),
                   CET1_after  = paste0(round((cap$CET1 - loss) / cap$RWA * 100, 2), "%")))
}
