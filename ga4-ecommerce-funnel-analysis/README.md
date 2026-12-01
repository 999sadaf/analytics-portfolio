# GA4 E-Commerce Funnel & Conversion Analysis

An end-to-end SQL funnel and conversion analysis using Google's public GA4 e-commerce dataset (`bigquery-public-data.ga4_obfuscated_sample_ecommerce`) in Google BigQuery.

## Project Progress
- [x] **Phase 1 (Days 1–2):** Schema exploration, session validation, and KPI definitions (`docs/metric_definitions.md`)
- [x] **Phase 2 (Day 3 - Query 1):** Overall session conversion rate (`sql/01_overall_conversion_rate.sql`)
- [x] **Phase 2 (Day 3 - Query 2):** 4-step e-commerce checkout funnel (`sql/02_ecommerce_funnel.sql`)
- [x] **Phase 2 (Day 3 - Query 3):** Funnel performance by first-touch traffic source (`sql/03_funnel_by_traffic_source.sql`)
- [x] **Phase 2 (Day 3 - Sanity Check):** Purchase revenue data quality audit (`sql/04_revenue_sanity_check.sql`)

## Repository Structure
```text
ga4-ecommerce-funnel-analysis/
├── README.md
├── docs/
│   └── metric_definitions.md
└── sql/
    ├── 01_overall_conversion_rate.sql
    ├── 02_ecommerce_funnel.sql
    ├── 03_funnel_by_traffic_source.sql
    └── 04_revenue_sanity_check.sql
```

## Key Findings (January 2021)
* Overall Conversion Baseline: Across 118,380 total unique sessions, 1,115 sessions completed a purchase, resulting in a 0.94% session conversion rate.
* Primary Funnel Bottleneck: The largest drop-off occurs between viewing a product (`view_item`: 23,105 sessions) and adding it to the cart (`add_to_cart`: 4,537 sessions), with only 19.64% progressing. Once shoppers add an item to their cart, intent strengthens sharply (47.59% proceed to `begin_checkout`, and 51.64% of checkout starters complete a `purchase`).
* Traffic Source Performance (First-Touch): While `google` drives the highest session volume (42,857 sessions), it has the lowest `view_item` → `add_to_cart` rate (17.52%). Higher-intent channels like `(data deleted)` (27.85% add-to-cart, 56.92% checkout-to-purchase) and `://googlemerchandisestore.com` (23.15% add-to-cart, 55.36% checkout-to-purchase) convert significantly better.

## Data Quality & Methodology Notes
* Session Definition: Sessions are defined as `CONCAT(user_pseudo_id, '_', ga_session_id)` rather than counting `session_start` events. Validation on `2021-01-31` showed 2,849 unique session IDs vs. 2,760 `session_start` events (an 89-session gap caused by midnight crossover visits).
* **Revenue Data Quality Audit:** Out of 1,204 total `purchase` events in January 2021 (across 1,115 purchasing sessions), **300 events (~24.9%) contain `NULL` or `$0` values in `ecommerce.purchase_revenue_in_usd` due to dataset obfuscation and promotional orders.
* Query Cost Optimization: All queries use wildcard tables (`events_*`) filtered via `_TABLE_SUFFIX` to prevent full-dataset scans.
