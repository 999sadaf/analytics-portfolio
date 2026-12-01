-- Goal: Audit purchase events for NULL or $0 revenue in January 2021
-- Result: 1,204 total purchase events | 300 events (~24.9%) with NULL or $0 revenue

SELECT
  COUNT(*) AS total_purchase_events,
  COUNTIF(ecommerce.purchase_revenue_in_usd IS NULL OR ecommerce.purchase_revenue_in_usd <= 0) AS null_or_zero_revenue_events
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20210101' AND '20210131'
  AND event_name = 'purchase';
