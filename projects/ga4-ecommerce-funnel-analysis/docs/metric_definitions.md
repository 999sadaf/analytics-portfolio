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
- **Implication:** repeat-purchase rates measure repeat purchasing per device, which understates repeat buyers.

## Purchase (two definitions)

- **Purchase event:** any event named `purchase`. Value: 1,204 events.
- **Revenue purchase event:** a purchase event with `purchase_revenue_in_usd` > 0. Value: 904 events.
- **Purchase session (any):** a session with at least one purchase event. Value: 1,115.
- **Purchase session (revenue):** a session with at least one revenue purchase event. Value: 845.
- **Primary definition:** revenue purchase. The 300 empty purchase events have no revenue, no order ID, and no items, so they look like tracking artifacts. Their cause is not confirmed.

## Order

A unique transaction, identified by `user_pseudo_id` + `ecommerce.transaction_id`.

- The transaction ID alone is not a safe key. One ID (594908) appears under two users with different amounts and dates.
- **Value (Jan 2021):** 894 distinct transaction IDs. After de-duplication by user and transaction ID, 895 orders are kept (the shared ID counts once for each user).
- A purchase session can contain more than one order. Orders and purchase sessions are different metrics.
- **Multi-order sessions:** 26 of 845 purchase sessions (3.1%) contained more than one order. Those sessions hold 76 orders. Check: 819 single-order sessions + 76 = 895.

## Conversion rate (session)

Purchase sessions ÷ total sessions.

- Any purchase: 1,115 ÷ 118,380 = **0.94%**
- Revenue purchase: 845 ÷ 118,380 = **0.71% (primary)**

## Funnel step rate

Two versions. Both count unique sessions reaching each step.

- **Step-to-step rate:** sessions at step N ÷ sessions at step N-1.
  - view_item → add_to_cart: 4,537 ÷ 23,105 = **19.64%**
  - add_to_cart → begin_checkout: 2,159 ÷ 4,537 = **47.59%**
  - begin_checkout → purchase (any): 1,115 ÷ 2,159 = **51.64%**
  - begin_checkout → purchase (revenue): 845 ÷ 2,159 = **39.14%**
- **Cumulative rate:** sessions at step N ÷ total sessions.
  - Viewing an item: 23,105 ÷ 118,380 = **19.52%**

Steps are counted independently, so a session can reach a step without the previous event. Integrity check: 0 purchase sessions skipped checkout. 6 cart sessions had no `view_item` event (0.13% of cart sessions).

## Traffic source (first-touch)

- **Definition:** `traffic_source.source` as recorded at the user's first visit. It describes how the user was acquired, not how the current session arrived.
- **Placeholders:** `<Other>` is a GA4 grouping for sources outside its top set. `(data deleted)` is a dataset obfuscation placeholder. Both are kept for reconciliation and excluded from comparisons.
- **`(direct)`:** GA4's own label for direct visits. In January 2021, 0 sessions had a missing source, so the group is not a catch-all for missing data.
- **Volume filter:** sources with at least 1,000 sessions. All five sources pass.
- **Reconciliation:** the five sources sum to 118,380 sessions and 845 revenue-purchase sessions.

## Revenue per session

Total purchase revenue ÷ total sessions (all sessions, including those with no purchase). This is not an average over purchasing sessions.

- Raw: $57,350 ÷ 118,380 = **$0.4845**
- Deduplicated: $56,880 ÷ 118,380 = **$0.4805**
- Both round to **$0.48**.

## Duplicate purchase event

Two or more revenue purchase events with the same user and transaction ID.

- **Jan 2021:** 9 duplicate events, all in the same session with the same amount.
- **Removal rule:** keep the earliest event per user + transaction ID (`ROW_NUMBER()` by event time).
- **Effect:** $470 removed (0.82% of revenue). No change to session conversion, because a session counts once.
- **Not caught by this rule:** same-session double-fires that carry different transaction IDs. See "Same-session double-fire" below.

## Same-session double-fire

A second purchase by the same device within one hour, in the same session as the first, with a different transaction ID.

- **Jan 2021:** 22 of 22 second orders within one hour were in the same session as the first (0 in a different session).
- **Treatment:** not a repeat purchase. Identified by the same-session check in `05`, because the transaction-ID rule does not remove them.

## Repeat purchaser

A device (`user_pseudo_id`) that placed a revenue purchase order, measured from de-duplicated orders (`05`).

- **Population:** 819 purchasing devices, minus 3 excluded devices, gives **816**.
- **Excluded devices (burst or artifact activity):**
  - 8635951: 6 orders in one session within 28 minutes, sharing transaction 594908 with another user.
  - 12545442: 11 orders, 6 of 10 gaps under 5 minutes, 9 burst orders within 31 minutes.
  - 2095299: 10 orders, 7 of 9 gaps under 5 minutes, 7 burst orders within 16 minutes.
- **Repeat definitions (base 816):**
  - **Any second order:** 39 devices (**4.8%**). Upper bound, includes same-session double-fires.
  - **Second order one hour or more later:** 17 devices (**2.1%**).
  - **Second order one day or more later:** 12 devices (**1.5%**). **Headline.**
- **Return timing (12 devices, one day or more):** median 8.34 days, p25 3.83, p75 11.79. Small base.
- **Gap:** minutes between a device's first and second order, divided by 1,440 (days).
- **Limit:** January is one month, so returns after late January are censored. All repeat rates are lower bounds.
