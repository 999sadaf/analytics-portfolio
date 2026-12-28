# US Retail Commercial Audit — Regional Profit Optimization

An end-to-end Tableau analysis of where a US retailer loses money, and what the data can and cannot say about why.

**View the interactive dashboard on Tableau Public**
[https://public.tableau.com:9443/views/USRetailCommercialAuditRegionalProfitOptimization/ExecutiveSummary?:language=en-US&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link 
](https://public.tableau.com/views/USRetailCommercialAuditRegionalProfitOptimization/ExecutiveSummary?:language=en-US&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link)
![State profit and loss map](01_state_map.png)

## Business question
Where does this retailer make and lose money, and what patterns sit behind the losses?

## Headline findings
- **Profit is concentrated.** West and East generate 70% of the $286.4K total profit. Central looks weak ($39.7K), but excluding Texas it earns $65.4K, more than South ($46.7K).
- **Losses cluster in four states.** Ten states lose $98.2K in total. Texas, Ohio, Pennsylvania and Illinois account for $70.9K of it (72%).
- **Texas is the largest single loss.** It ranks #3 in sales ($170K) but lost $25.7K at a -15.1% margin, negative in every year (-18.0%, -7.3%, -12.6%, -20.4%), while the rest of the US stayed between 13.5% and 15.3%.
- **Heavy discounting is the strongest pattern.** 42% of Texas order lines and 41% of Ohio/Pennsylvania/Illinois order lines carry a discount above 20%, against 4.5% in the rest of the US. Above a 40% discount, every group loses money (Texas -159%, OH/PA/IL -98%, rest of US -48%).
- **Some products lose money across regions.** Tables lose in East (-$11.0K), South (-$4.6K) and Central (-$3.6K). Bookcases lose in three regions, as do Machines.

## Dashboard walkthrough
The workbook is a six-part Tableau story that moves from broad to specific.

| # | Page | Question it answers |
|---|---|---|
| 1 | Regional overview | Where is profit made, and why does Central look weak? |
| 2 | State profit and loss map | Which states lose money? |
| 3 | City-level extremes | Which cities drive the gains and the losses? |
| 4 | Trend analysis | How have top and bottom cities moved, and what is Texas's margin by year? |
| 5 | Root-cause diagnostics | What do the losing states have in common? |
| 6 | Conclusions and recommendations | What should be done first? |

![Margin by discount band](04_discount_bands.png)

## Texas recovery scenario
A parameter-driven model on the diagnostic page. A slider sets a target margin, and the model calculates the profit improvement if Texas earned that margin on its current sales.

- At **0%** (break-even): **$25.7K**, the size of Texas's loss.
- At the **12.47% national margin**: about **$47K**.
- This is an **upper-bound scenario, not a forecast**. It assumes Texas keeps the same sales while its margin improves.

## Data
- **Source:** Tableau Sample Superstore (practice data), Orders and Returns tables.
- **Scope:** 9,994 order lines, 2023-2026, US only (a data source filter removes non-US rows). 604 distinct city-state combinations.
- **Unit:** one row is one **order line**, not one order.
- The Returns table is in the data source but is not used in the final analysis.

## Method
| Field | Definition |
|---|---|
| Profit Margin % | `SUM([Profit]) / SUM([Sales])` |
| City-State | `[City] + ", " + [State/Province]`, which avoids merging same-named cities |
| Loss Group | Texas, OH / PA / IL, or Rest of US, based on `[State/Province]` |
| Discount Band | No discount, up to 20%, 21-40%, over 40% |
| Target Margin % | Float parameter (0-20%) driving the Texas scenario |
| Texas Upside Scenario | `SUM(Texas Sales) * [Target Margin %] - SUM(Texas Profit)` |
| Top / Bottom 10 sets | Ten city-states with the highest and lowest total profit |

Definitions used in the findings:
- **Loss-making state:** negative total profit over 2023-2026.
- **Share of order lines above 20% discount:** order lines with a discount above 20% divided by all order lines in that group. "Rest of US" excludes TX, OH, PA and IL.
- All dollar figures are **cumulative across 2023-2026**, not annual.

## Recommendations
1. **Pilot discount controls in Texas first,** for example approval for discounts above 20%, then extend to Ohio, Pennsylvania and Illinois. Break-even in the four states is worth $70.9K, about 25% of total profit (upper bound; assumes sales hold).
2. **Audit pricing and cost** on Tables, Bookcases and Machines.
3. **Track monthly** the share of order lines above 20% discount and the margin by discount band, for the four states against the rest.

## Limitations
- This is a practice dataset, so the findings are illustrative.
- The discount link is a **pattern, not proof of cause**. The data holds no information on pricing policy, sales incentives, product cost or acquisition cost.
- The Top and Bottom 10 city sets are chosen by total profit, so the bottom group will look negative by construction.
- Some discount bands are small. For example, the rest of the US has under 1% of its order lines in the 21-40% band, so those margins are less reliable.
- Dollar scenarios assume sales volume holds when discounts change.

## What I would do next
I left these out to keep the audit focused on one question.
- Test whether the worst cities stay bad when ranked on 2023-2024 only, then check 2025-2026, to separate real persistence from selection effects.
- Examine whether product mix explains the extra loss above a 40% discount.
- Add return rates by sub-category (returned orders divided by orders).
- Validate the recommendations against cost and acquisition data, which this dataset doesn't include.

## Tools
Tableau Public: calculated fields, parameters, sets, dashboards, story points and annotations.

## Repository contents
```
us-retail-audit/
  01_state_map.png
  02_margin_by_year.png
  03_loss_making_states.png
  04_discount_bands.png
  05_texas_scenario.png
  README.md
```

## Author
**Sadaf Munir** 
