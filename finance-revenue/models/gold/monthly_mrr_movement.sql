MODEL (
  name fin_gold.monthly_mrr_movement,
  kind FULL,
  grain month_start,
  description 'Monthly MRR movement in CENTS for paying accounts, test accounts excluded. opening + new - churned = closing. churned_mrr_cents is REVENUE churn (MRR of subscriptions whose end_date falls in the month), not customer churn. The last month (2026-12) is partial and ends on as_of_date (2026-12-01).',
  assertions (
    unique_values(columns := (month_start)),
    not_null(columns := (month_start, opening_mrr_cents, new_mrr_cents, churned_mrr_cents, closing_mrr_cents))
  )
);

WITH months AS (
  SELECT
    m AS month_start,
    LEAST((m + INTERVAL '1 month' - INTERVAL '1 day')::DATE, @as_of_date::DATE) AS month_end
  FROM (
    SELECT DISTINCT DATE_TRUNC('month', invoice_date)::DATE AS m
    FROM fin_silver.invoices
    WHERE invoice_date >= DATE '2025-01-01' AND invoice_date <= @as_of_date::DATE
  ) AS g
),
subs AS (
  SELECT subscription_id, subscription_mrr_cents AS mrr_cents, start_date::DATE AS start_date, end_date::DATE AS end_date
  FROM fin_gold.subscriptions
  WHERE NOT is_test
)
SELECT
  m.month_start::TIMESTAMP AS month_start, -- First day of the month
  m.month_end, -- Last day of the month (capped at as_of_date)
  COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.start_date <= m.month_start - 1 AND (s.end_date IS NULL OR s.end_date > m.month_start - 1)), 0)::BIGINT AS opening_mrr_cents, -- MRR in CENTS active the day before the month starts
  COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.start_date >= m.month_start AND s.start_date <= m.month_end), 0)::BIGINT AS new_mrr_cents, -- MRR in CENTS of subscriptions that started in the month
  COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.end_date >= m.month_start AND s.end_date <= m.month_end), 0)::BIGINT AS churned_mrr_cents, -- Revenue churn: MRR in CENTS of subscriptions whose end_date falls in the month
  (COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.start_date >= m.month_start AND s.start_date <= m.month_end), 0)
    - COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.end_date >= m.month_start AND s.end_date <= m.month_end), 0))::BIGINT AS net_new_mrr_cents, -- new minus churned MRR in CENTS
  COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.start_date <= m.month_end AND (s.end_date IS NULL OR s.end_date > m.month_end)), 0)::BIGINT AS closing_mrr_cents, -- MRR in CENTS active at month end
  COUNT(*) FILTER (WHERE s.start_date >= m.month_start AND s.start_date <= m.month_end)::INT AS new_subscriptions, -- Subscriptions started in the month
  COUNT(*) FILTER (WHERE s.end_date >= m.month_start AND s.end_date <= m.month_end)::INT AS churned_subscriptions -- Subscriptions ended in the month (subscriptions, not accounts)
FROM months AS m
LEFT JOIN subs AS s ON TRUE
GROUP BY m.month_start, m.month_end
