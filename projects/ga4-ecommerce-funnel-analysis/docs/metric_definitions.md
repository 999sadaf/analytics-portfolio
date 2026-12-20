# Metric definitions

Dataset: `bigquery-public-data.ga4_obfuscated_sample_ecommerce`, January 2021 (`_TABLE_SUFFIX` 20210101 to 20210131).

## Session
A group of interactions by one visitor on one device, ending after 30 minutes of inactivity (GA4's rule).

- **Identifier:** `user_pseudo_id` + `ga_session_id`, combined as one key.
- **Why not `ga_session_id` alone:** it is a timestamp-based number, so two visitors can share it.
- **Why not one event:** a session contains many events (page views, item views, cart actions, purchases).
- **Value (Jan 2021):** 118,380 sessions. 0 of 1,210,147 events lacked a `ga_session_id`.

## User (device)
In this dataset, `user_pseudo_id` identifies a browser or device, not a person.

- One person on two devices counts as two users, and so do two people sharing one device.
- `user_id` is set only when a visitor is logged in, and it is mostly empty in this sample. Check with a count before relying on it.
- Implication: repeat-purchase rates measure repeat purchasing per device, which understates repeat buyers.

## Purchase (two definitions)
- **Purchase event:** any event named `purchase`. Value: 1,204 events.
- **Revenue purchase event:** a purchase event with `purchase_revenue_in_usd` > 0. Value: 904 events.
- **Purchase session (any):** a session with at least one purchase event. Value: 1,115.
- **Purchase session (revenue):** a session with at least one revenue purchase event. Value: 845.
- **Primary definition:** revenue purchase. The 300 empty purchase events have no revenue, no order ID, and no items, so they look like tracking artifacts. Their cause is not confirmed.

## Order
A unique transaction, identified by `user_pseudo_id` + `ecommerce.transaction_id`.

- The transaction ID alone is not a safe key. One ID (594908) appears under two users with different amounts and dates.
- Value (Jan 2021): 894 distinct transaction IDs. After de-duplication, 895 orders are kept (one ID is shared by two users).
- A purchase session can contain more than one order. Orders and purchase sessions are different metrics.

## Conversion rate (session)
Purchase sessions ÷ total sessions.

- Any purchase: 1,115 ÷ 118,380 = **0.94%**
- Revenue purchase: 845 ÷ 118,380 = **0.71%** (primary)

## Funnel step rate
Two versions. Both count unique sessions reaching each step.

- **Step-to-step rate:** sessions at step N ÷ sessions at step N-1.
  - view_item → add_to_cart: 4,537 ÷ 23,105 = **19.64%**
  - add_to_cart → begin_checkout: 2,159 ÷ 4,537 = **47.59%**
  - begin_checkout → purchase (any): 1,115 ÷ 2,159 = **51.64%**
  - begin_checkout → purchase (revenue): 845 ÷ 2,159 = **39.14%**
- **Cumulative rate:** sessions at step N ÷ total sessions.
  - Viewing an item: 23,105 ÷ 118,380 = **19.52%**

Steps are counted independently, so a session can reach a step without the previous event. Integrity check: 0 purchase sessions skipped checkout. 6 cart sessions had no view_item event (0.13% of cart sessions).

## Revenue per session
Total purchase revenue ÷ total sessions (all sessions, including those with no purchase). This is not an average over purchasing sessions.

- Raw: $57,350 ÷ 118,380 = **$0.4845**
- Deduplicated: $56,880 ÷ 118,380 = **$0.4805**
- Both round to **$0.48**.

## Duplicate purchase event
Two or more revenue purchase events with the same user and transaction ID.

- Jan 2021: 9 duplicate events, all in the same session with the same amount.
- Removal rule: keep the earliest event per user + transaction ID (`ROW_NUMBER()` by event time).
- Effect: $470 removed (0.82% of revenue). No change to session conversion, because a session counts once.
