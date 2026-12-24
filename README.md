# Political donation diversification in India

An exploratory study of electoral bonds and the political economy of access.

Why would an organization finance competing political parties? One possibility is that it treats political contributions as a form of insurance against changes in government. The same contribution may also reflect ideology, relationships across states, or simply the opportunity to distribute a large donation across recipients. This project starts with the descriptive evidence and leaves the causal question open.

## The data

The analysis uses matched electoral bond disclosures covering April 2019 to January 2024. The sample contains 16,519 paid, matched organizational purchases by 856 donors, worth about INR 117.43 billion.

Three findings stand out:

- 188 donors (22.0%) funded more than one party. These donors account for 70.9% of the value of observed organizational purchases.
- 94 donors purchased bonds ultimately redeemed by multiple parties on the same date; 37 did so for both the BJP and Congress.
- Diversification is more frequent among larger contributors, but mechanically becomes more likely when a donor purchases more bonds.

These are descriptive results. A donation is not evidence of bribery, and simultaneous donations do not establish a donor's motives.

## Figures

| Expenditure and diversification | Contemporaneous diversification |
| --- | --- |
| ![Diversification by expenditure quartile](figures/Donation_Expenditure_Quartiles.png) | ![Diversification across time windows](figures/Contemporaneous_Political_Diversification.png) |
| **Donation concentration** | **Transaction opportunity** |
| ![Donor and value concentration](figures/Political_Donation_Concentration.png) | ![Diversification by number of bonds](figures/Bond_Count_and_Diversification.png) |

## Repository

- `code/` contains the data preparation and analysis scripts.
- `data/bonds/` contains derived donation portfolios, aggregates, and exploratory event-study tables.
- `data/elections/` contains an assembly-election chronology and selected midterm government changes.
- `figures/` contains the four 300 DPI figures.
- `notes/` explains the calculations, limitations, and proposed next steps.

The raw data are not redistributed here. Obtain the matched bond data from [Dataful](https://dataful.in/datasets/19700/) or construct the match from [ECI disclosures](https://www.eci.gov.in/disclosure-of-electoral-bonds/).

## Reproducing the bond calculations

PowerShell 7 and the original Dataful ZIP are sufficient for the descriptive analysis. From the repository root:

```powershell
pwsh -File code/analyze_bonds.ps1 -Zip "path/to/19700- Dataful.zip"
pwsh -File code/plot_figures.ps1
```

The first command writes the four figure input tables and donor portfolios to `data/bonds/`. The plotting script uses System.Drawing on Windows. The exploratory election-window script is documented in the notes.

