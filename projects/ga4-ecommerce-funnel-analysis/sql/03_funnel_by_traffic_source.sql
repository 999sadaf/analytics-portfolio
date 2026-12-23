-- Goal: 4-step funnel and step-to-step rates by first-touch traffic source (Jan 2021)
-- Question: do users first acquired through each source reach each funnel step at different rates?
-- traffic_source.source is FIRST-TOUCH (how the user was first acquired), not how this session arrived.
-- Session definition: user_pseudo_id + ga_session_id (see 01).
-- Purchase definition: a session counts as purchased if it has a purchase event with revenue > 0.
--   Same definition as 02's purchase_sessions_with_revenue and the README's primary definition.
-- Reconciliation (no volume filter): 118,380 sessions and 845 purchase sessions across all sources. Verified.
-- Volume filter: sources with at least 1,000 sessions. All five sources currently pass, so the filter hides nothing.
-- Placeholder sources:
--   <Other>        GA4 grouping for sources outside its top set. Kept for reconciliation, excluded from comparisons.
--   (data deleted) Dataset obfuscation placeholder. Kept for reconciliation, excluded from comparisons.
--   (direct)  GA4's own label for direct visits. Checked in 04 (Query 6): no sessions had a missing source,
--    so this group is not a catch-all for missing data.
-- Results (revenue definition):
--   google: 42,857 sessions | add-to-cart 17.52% | checkout 46.51% | purchase 40.03%
--   shop.googlemerchandisestore.com: 8,927 sessions | add-to-cart 23.15% | checkout 52.48% | purchase 41.63%
-- Observational only. Differences between sources do not show that a source caused more purchases.


-- Step 1: One row per EVENT, with session ID, event name, and first-touch source
WITH session_events AS (
  SELECT
    event_name,
    CONCAT(
      user_pseudo_id,
      '_',
      CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)
    ) AS session_id,
    COALESCE(traffic_source.source, '(direct)') AS traffic_source,
    ecommerce.purchase_revenue_in_usd AS revenue  -- money from this purchase event
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE _TABLE_SUFFIX BETWEEN '20210101' AND '20210131'
),

--Step 2: Collapse to one row per SESSION within each traffic source.
-- Each flag is TRUE if at least one event in that session matched the condition,
-- so a session with many events still counts once per stage.
sessions AS (
  SELECT traffic_source, session_id, 
  LOGICAL_OR(event_name = 'view_item') AS viewed_item,
    LOGICAL_OR(event_name = 'add_to_cart') AS added_to_cart,
    LOGICAL_OR(event_name = 'begin_checkout') AS began_checkout,
    LOGICAL_OR(event_name = 'purchase') AS purchased,
    LOGICAL_OR(event_name = 'purchase' AND COALESCE(revenue, 0) > 0) AS purchased_with_revenue 
  from session_events
  GROUP BY traffic_source, session_id
),

-- Step 3: Count unique sessions at each funnel stage per traffic source
session_count AS (
  SELECT
    traffic_source,
    COUNT(DISTINCT session_id) AS total_sessions,
    COUNTIF(viewed_item) AS view_item_sessions,
    COUNTIF(added_to_cart) AS add_to_cart_sessions,
    COUNTIF(began_checkout) AS begin_checkout_sessions,
    COUNTIF(purchased_with_revenue) AS purchase_sessions
  FROM sessions
  GROUP BY traffic_source
)

-- Step 4: Step-to-step rates, filtered to sources with enough volume, ordered by volume
SELECT
  traffic_source,
  total_sessions,
  view_item_sessions,
  add_to_cart_sessions,
  begin_checkout_sessions,
  purchase_sessions,
  SAFE_DIVIDE(add_to_cart_sessions, view_item_sessions) * 100 AS add_to_cart_rate,
  SAFE_DIVIDE(begin_checkout_sessions, add_to_cart_sessions) * 100 AS begin_checkout_rate,
  SAFE_DIVIDE(purchase_sessions, begin_checkout_sessions) * 100 AS purchase_rate
FROM session_count
WHERE total_sessions >= 1000  -- volume filter runs after grouping, so it sits in the outer query
ORDER BY total_sessions DESC;

