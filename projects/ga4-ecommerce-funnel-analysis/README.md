# GA4 E-Commerce Funnel & Conversion Analysis

An end-to-end SQL analysis of Google's public GA4 e-commerce dataset (`bigquery-public-data.ga4_obfuscated_sample_ecommerce`) in Google BigQuery, covering January 2021. The project defines the metrics, builds a session-level funnel, audits purchase revenue, compares traffic sources, and documents the limits of the data. Repeat-purchase analysis, significance testing, and an experiment design are in progress.

## Project Status

**Done**
- [x] Metric definitions and session logic (`docs/metric_definitions.md`)
- [x] Overall session conversion rate (`sql/01_overall_conversion_rate.sql`)
- [x] Four-step funnel with step-to-step and cumulative rates (`sql/02_ecommerce_funnel.sql`)
- [x] Purchase revenue audit and de-duplication (`sql/04_revenue_sanity_check.sql`)
- [x] Multi-order session check (Query 5 in `sql/04_revenue_sanity_check.sql`)
- [x] Funnel by first-touch traffic source on the revenue definition, reconciled to the totals (`sql/03_funnel_by_traffic_source.sql`)

**In progress**
- [ ] Repeat purchasers by device, using a window function
- [ ] Two-proportion z-test with a 95% confidence interval for the add-to-cart gap between traffic sources
- [ ] A/B test design, with sample size and decision rule (`docs/ab_test_design.md`)
- [ ] Written memo for a non-technical audience

## Repository Structure

```
ga4-ecommerce-funnel-analysis/
├── README.md
├── docs/
│   ├── metric_definitions.md
│   └── ab_test_design.md          (planned)
└── sql/
    ├── 01_overall_conversion_rate.sql
    ├── 02_ecommerce_funnel.sql
    ├── 03_funnel_by_traffic_source.sql
    └── 04_revenue_sanity_check.sql
```

## Key Findings (January 2021)

- **Overall conversion:** Across 118,380 sessions, 845 completed a purchase with revenue, a session conversion rate of 0.71%. Counting any purchase event gives 1,115 sessions and 0.94%. Revenue is the primary definition, because 270 purchase sessions have no revenue, no items, and no order ID.
- **Primary funnel bottleneck:** The largest drop is from viewing a product (`view_item`, 23,105 sessions) to adding it to the cart (`add_to_cart`, 4,537 sessions), with 19.64% progressing. Only 19.52% of all sessions view an item.
- **Checkout stage:** 47.59% of cart sessions begin checkout. Of checkout sessions, 39.14% complete a revenue purchase. About 61% of checkout starts do not end in a revenue purchase.
- **Funnel integrity:** No purchase session skipped the checkout step. Six cart sessions (0.13%) had no `view_item` event, so the funnel is effectively sequential.
- **Traffic source (first-touch, revenue definition):** The sources differ most at add-to-cart. `google` (42,857 sessions) converts 17.52% of product views to cart adds. `shop.googlemerchandisestore.com` (8,927 sessions) converts 23.15%. Checkout-to-purchase is similar across the two (40.03% and 41.63%), so the checkout stage shows no clear difference. The `(data deleted)` source (27.85% add-to-cart) is a placeholder and is excluded from comparisons.

## Data Quality & Methodology

- **Session definition:** `user_pseudo_id` + `ga_session_id`, not `session_start` events. On 2021-01-31, there were 2,849 unique session IDs against 2,760 `session_start` events. The 89-session gap may reflect visits that cross midnight.
- **Missing session IDs:** 0 of 1,210,147 events.
- **Purchase revenue audit:** Of 1,204 `purchase` events, 904 have revenue above zero and 300 (24.9%) have NULL or $0 revenue. The 300 are 295 events in 270 sessions with no revenue, plus 5 events inside sessions that also had a real purchase. The empty events have no order ID and no items, which suggests tracking artifacts. The cause is not confirmed.
- **Duplicate purchase events:** Of 904 revenue events, 894 distinct transaction IDs appear. Deduplicating by user and transaction ID removes 9 same-session duplicates, keeping the earliest event. Revenue falls from $57,350 to $56,880, a $470 difference (0.82%).
- **Shared transaction ID:** Transaction 594908 appears under two different users, with different amounts ($113 and $74) on different dates (20 and 24 January). Both events are kept, because the evidence points to two customers and an ID collision.
- **Multi-order sessions:** 26 of 845 purchase sessions (3.1%) contained more than one order. Those sessions hold 76 orders. Check: 819 single-order sessions + 76 = 895 orders.
- **Revenue per session:** $0.48 before and after de-duplication, using all 118,380 sessions as the denominator.
- **Reconciliation:** The five traffic-source groups sum to 118,380 sessions and 845 revenue-purchase sessions.
- **Query cost:** All queries use `events_*` with a `_TABLE_SUFFIX` filter, so only January tables are scanned.

## Limitations

- This is observational data. It cannot show that a traffic source caused more purchases.
- Traffic source is first-touch, so it describes how the user was acquired, not how the current session arrived.
- `<Other>`, `(direct)`, and `(data deleted)` are GA4 groupings or placeholders, not clean channel definitions. `(direct)` also merges missing sources.
- `user_pseudo_id` identifies a browser or device, not a person. Repeat-purchase rates understate repeat buyers, and one person on two devices counts as two users.
- The sample covers one month, so any repeat-purchase timing is a lower bound.

## How to Reproduce

1. Open BigQuery. Sandbox mode works and needs no billing account.
2. Run each query in `sql/` one at a time. Highlight a single query, then click Run. Each query is a complete statement with its own `WITH` block.
3. Compare your output with the expected values in the header of each file.
