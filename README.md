# Venice's MoSE Flood Barrier: average effect and long-term efficiency

Quasi-experimental study of the MoSE mobile barrier system in Venice, written in R.
It asks two questions:

1. **Does MoSE work?** How much does it lower the tide level in the city compared with the open sea?
2. **How often will it have to be raised?** How does the number of closures change as the mean sea level rises?

The full write-up is in [`Venice's MoSE Flood Barrier System.pdf`](Venice's%20MoSE%20Flood%20Barrier%20System.pdf).

## Main results

| Question | Method | Result |
|---|---|---|
| Average effect of MoSE | 2×2 difference-in-differences | **−45.7 cm** at Punta Salute during tides ≥ 110 cm (95% CI: −51.6 to −39.7), robust SE 3.05 |
| Effect over time | Event study by season | −40.5, −50.6, −55.4 and −39.2 cm in the four seasons after 2020 |
| Long-term efficiency | Log-linear model, Newey-West SE | **+7.5%** triggering events (≥ 110 cm) for each extra cm of mean sea level (95% CI: 6.3–8.8%) |

Predicted triggering events per year, from a 2010–2019 baseline of 34.1 cm:

| Rise in mean sea level | Approximate year | Events per year |
|---|---|---|
| Baseline | – | 7 |
| +5 cm | 2025 | 11 |
| +10 cm | 2036 | 16 |
| +20 cm | 2057 | 34 |

![Event study, connected](event_study_connected.png)

## Method in brief

- **DiD design.** The outcome is *Y = peak at Punta Salute (city) − sea level at the ISMAR-CNR platform*. Big tides (≥ 110 cm at sea) are the treated group and moderate tides (80–99 cm) are the control group. Treatment starts with the first closure on 3 October 2020. The sample has 753 high tides from 2015 to 2023.
- **Event study.** One dummy per season (October–September), interacted with the treatment. It tests parallel trends before 2020 and shows the effect season by season.
- **Falsification tests.** A placebo outcome (sea level), placebo groups (90–99 cm vs 80–89 cm), a placebo date (2018) and sea level as a control. None of the placebos finds an effect.
- **Long-term model.** ln(n110 + 1) regressed on annual mean sea level, 1924–2019 (96 years), with Newey-West standard errors. The model is checked out of sample for 2020–2025 (68 events observed, 50 predicted), and the paper discusses what that means.

## Limitations

- The pre-2020 trends are not perfectly parallel (joint test p = 0.03). The paper argues that, if anything, this makes the estimated effect smaller than the true one.
- The long-term model may overestimate the effect of sea level, because stormy years raise both the mean sea level and the number of big tides.
- It does not cover costs, benefits, ecology or shipping. A cost-benefit analysis is suggested as further work.

## Repository contents

| File | Description |
|---|---|
| `mose_results.R` | All the analysis: descriptives, DiD, robust and clustered SE, assumption tests, event study, falsification tests, long-term model and scenarios |
| `Data.xlsx` | Data used by the script. Sheets: `regression_no_Mose`, `did_tides`, `annual_ISPRA` |
| `Venice's MoSE Flood Barrier System.pdf` | The paper |
| `event_study_connected.png`, `event_study_disconnected.png` | Event-study figures produced by the script |

## How to run

Requires R and these packages: `readxl`, `ggplot2`, `sandwich`, `lmtest`.

```r
install.packages(c("readxl", "ggplot2", "sandwich", "lmtest"))
```

Set the working directory to the folder of this repository (in RStudio: *Session → Set Working Directory → To Source File Location*), then run `mose_results.R`. It reads `Data.xlsx` and saves the two figures in the same folder.

## Data sources

- Hourly sea level at Punta Salute and at the ISMAR-CNR platform: Centro Maree, Municipality of Venice (2015–2023).
- Dates of the MoSE closures: Autorità per la Laguna.
- Annual mean sea level and annual number of tides above 80 cm and 110 cm at Punta Salute: ISPRA.

The data belongs to these institutions. Please check their terms before reusing it.

## Use of AI tools

Parts of the R code (marked `AI written` in the script) and one table in the paper were produced with the support of AI tools. The study design, the analysis and the interpretation are my own.

## Author

Fabio Grande, Autumn 2026
