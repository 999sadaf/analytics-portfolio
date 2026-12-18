# Analytics Portfolio

Data and business analytics projects covering SQL, Tableau, Excel, and statistical analysis. Each project includes its question, data, method, findings, and limitations, so the work can be reproduced and reviewed.

**Contact:** Sadaf Munir · sadafmunir903@gmail.com · www.linkedin.com/in/sadaf-munir-7b9563255 
---

## Projects

| # | Project | Tools | Status | Summary |
|---|---------|-------|--------|---------|
| 1 | [GA4 E-Commerce Funnel & Conversion Analysis](https://github.com/999sadaf/analytics-portfolio/tree/main/ga4-ecommerce-funnel-analysis) | BigQuery (SQL), Python | Analysis complete; statistical test and memo in progress | Session conversion, checkout funnel, traffic-source comparison, and revenue data audit on Google's public GA4 dataset |
| 2 | [US Retail Profit & Discount Audit](https://github.com/999sadaf/analytics-portfolio/tree/main/us-retail-profit-discount-audit) | Tableau | Complete | Texas lost $25.7K at a -15.1% margin; four states hold 72% of state-level losses, linked to heavy discounting. $47K upper-bound recovery scenario on 9,994 order lines. [Live dashboard](https://public.tableau.com/views/USRetailCommercialAuditRegionalProfitOptimization/ExecutiveSummary?:language=en-US&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link) |
| 3 | [Customer Churn & Revenue Retention Analysis](https://github.com/999sadaf/analytics-portfolio/tree/main/customer-churn-analysis) | Excel, PowerPoint | Analysis complete; Tableau dashboard in progress | Segmented 7,043 customers by contract type, tenure, and payment method to quantify $121K in monthly revenue at risk |

## In Progress

- **`churn-dashboard`**: an interactive Tableau dashboard built on the churn analysis, with KPI cards, segment filters, and a retention-priority view
- **`fraud-detection`**: anomaly detection on transaction data using SQL rules and statistical outlier methods
- **`measurement`**: experiment design and measurement frameworks, including sample-size planning and A/B test evaluation
- **`notes`**: written notes on SQL patterns, statistics, and lessons learned from each project

## Repository Structure

```
analytics-portfolio/
├── README.md
├── projects/
│   ├── ga4-ecommerce-funnel-analysis/
│   ├── us-retail-profit-discount-audit/
│   ├── customer-churn-analysis/
│   ├── measurement/              (in progress)
│   ├── churn-dashboard/          (in progress)
│   └── fraud-detection/          (in progress)
└── notes/
```

Each project folder contains its own README with the question, data source, method, and findings, plus the code or files used to produce them.

## Skills

- **SQL (BigQuery):** window functions, CTEs, session-level modeling, data quality audits
- **Tableau:** dashboard design, calculated fields, interactive filters
- **Excel:** statistical and scenario modeling, data cleaning, pivot analysis
- **Python:** pandas, NumPy, statistical testing
- **Statistics:** conversion analysis, two-proportion tests, confidence intervals, sample-size planning
- **Communication:** executive reporting, PowerPoint presentations, written memos for non-technical audiences

## Highlights

**GA4 E-Commerce Funnel.** Across 118,380 sessions in January 2021, 0.71% completed a purchase with revenue. The largest drop-off is from product view to add-to-cart (19.64% progression). A revenue audit found 300 purchase events with no revenue, which were excluded from the primary definition, and removed 9 duplicate purchase events ($470, 0.82% of revenue).

**US Retail Profit & Discount Audit.** Discounts averaged 37% on loss-making orders versus 13% nationally, driving a -15.1% margin loss ($25.7K). A discount-reduction scenario models a $47K profit recovery.

**Customer Churn Analysis.** Contract type, tenure, and payment method separate high-risk from stable customers. Ranking retention actions by revenue impact puts $121K in monthly revenue at risk into a prioritized plan.

## Notes on Methodology

- Analyses are based on public or simulated datasets, so findings describe those datasets and are not statements about any real company.
- Observational findings (for example, differences between traffic sources) are not evidence of causation. Experiments are proposed where causal claims matter.
- Each project documents its data limitations and the decisions made when cleaning the data.

## Reproducing the Work

1. Clone the repository.
2. For SQL projects, run the queries in `sql/` in order in Google BigQuery. The GA4 project uses the public `bigquery-public-data` dataset and runs in sandbox mode with no billing required.
3. For Excel and Tableau projects, open the workbook or Tableau file in each project folder.
