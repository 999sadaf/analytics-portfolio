# GA4 E-Commerce Funnel & Conversion Analysis

An end-to-end SQL funnel and conversion analysis using Google's public GA4 e-commerce dataset (`bigquery-public-data.ga4_obfuscated_sample_ecommerce`) in Google BigQuery, January 2021.

## Project Progress

- [x] Phase 1 (Days 1–2): Schema exploration, session validation, KPI definitions (`docs/metric_definitions.md`)
- [x] Phase 2 (Day 3, Query 1): Overall session conversion rate (`sql/01_overall_conversion_rate.sql`)
- [x] Phase 2 (Day 3, Query 2): 4-step e-commerce funnel (`sql/02_ecommerce_funnel.sql`)
- [x] Phase 2 (Day 3, Query 3): Funnel by first-touch traffic source (`sql/03_funnel_by_traffic_source.sql`)
- [x] Phase 2 (Day 3, Sanity Check): Purchase revenue audit and de-duplication (`sql/04_revenue_sanity_check.sql`)
- [ ] Phase 2 follow-up: multi-order session check, and traffic-source rates on the revenue-based definition
- [ ] Phase 3: Repeat purchasers, statistical test (two-proportion z-test with confidence interval), A/B test design
- [ ] Phase 4: Memo, final README, public repository

## Repository Structure

```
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

- **Overall conversion:** Across 118,380 unique sessions, 0.71% completed a purchase with revenue (845 sessions). Counting any purchase event gives 0.94% (1,115 sessions). Revenue is the primary definition, because 270 purchase sessions have no revenue, items, or order ID.
- **Primary funnel bottleneck:** The largest drop-off is from viewing a product (`view_item`: 23,105 sessions) to adding it to the cart (`add_to_cart`: 4,537 sessions), with only 19.64% progressing. Only 19.52% of sessions view an item at all.
- **Checkout stage:** 47.59% of cart sessions begin checkout. Of checkout sessions, 39.14% complete a revenue purchase (51.64% on the any-purchase definition). That leaves roughly 61% of checkout starts without a revenue purchase.
- **Traffic source (first-touch, any-purchase definition, not yet revised):** `google` drives the highest session volume (42,857 sessions) but has the lowest view-to-cart rate (17.52%). `(data deleted)` (27.85% add-to-cart, 56.92% checkout-to-purchase) and `://googlemerchandisestore.com` (23.15% add-to-cart, 55.36% checkout-to-purchase) convert better. These rates will be re-run on the revenue-based definition before they go in the memo.

## Data Quality & Methodology

- **Session definition:** `user_pseudo_id` + `ga_session_id`, not `session_start` events. Validation on 2021-01-31 showed 2,849 unique session IDs vs. 2,760 `session_start` events (an 89-session gap, which may be midnight-crossover visits).
- **Missing session IDs:** 0 of 1,210,147 events.
- **Purchase revenue audit:** Of 1,204 `purchase` events, 904 have revenue above zero and 300 (24.9%) have NULL or $0 revenue. The 300 are 295 events in 270 sessions with no revenue, plus 5 inside sessions that also had a real purchase. The empty events have no order ID and no items, which suggests tracking artifacts. The cause is not confirmed.
- **Duplicate purchase events:** Of 904 revenue events, 894 distinct order IDs appear. Nine same-session duplicates were removed (keeping the earliest event per user + transaction ID). Raw revenue of $57,350 becomes $56,880 after dedup, a $470 difference (0.82%).
- **Shared transaction ID:** Transaction 594908 appears under two different users, with different amounts ($113 and $74) on different dates (20 and 24 January). Both events are kept, because they look like two customers and an ID collision.
- **Revenue per session:** $0.48 before and after dedup.
- **Limitations:** This is observational data. It cannot show that a traffic source caused more purchases. `user_pseudo_id` is a device, so repeat-purchase rates understate repeat buyers. Traffic source is first-touch, not the source of the current session.
- **Query cost:** All queries use `events_*` with a `_TABLE_SUFFIX` filter, so only January tables are scanned.

## How to Reproduce

1. Open BigQuery (sandbox mode works, no card needed).
2. Run each query in the `sql/` folder in order. Highlight one query at a time, then click Run. Each query is a complete statement with its own `WITH` block.
3. Compare your results with the expected values noted in the header of each file.
