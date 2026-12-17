MODEL (
  name fin_gold.revenue_churn_quarterly,
  kind FULL,
  grain period_end,
  description 'Quarterly REVENUE churn in CENTS for paying accounts, test accounts excluded. Each row is a 3-month window (period_open, period_end] anchored on as_of_date; the headline row is the quarter ending 2026-12-01. revenue_churn_rate = churned_mrr_cents / opening_mrr_cents. This is revenue churn of MRR, not customer (logo) churn.',
  assertions (
    unique_values(columns := (period_end)),
    not_null(columns := (period_end, opening_mrr_cents, churned_mrr_cents, closing_mrr_cents, is_headline))
  )
);

WITH windows AS (
  SELECT
    j,
    (@as_of_date::DATE - (3 * (j + 1)) * INTERVAL '1 month')::DATE AS period_open,
    (@as_of_date::DATE - (3 * j) * INTERVAL '1 month')::DATE AS period_end
  FROM (
    SELECT DENSE_RANK() OVER (ORDER BY m DESC) - 1 AS j
    FROM (
      SELECT DISTINCT DATE_TRUNC('month', invoice_date)::DATE AS m
      FROM fin_silver.invoices
      WHERE invoice_date <= @as_of_date::DATE
    ) AS mm
  ) AS jj
  WHERE j <= 6
),
subs AS (
  SELECT subscription_id, subscription_mrr_cents AS mrr_cents, start_date::DATE AS start_date, end_date::DATE AS end_date
  FROM fin_gold.subscriptions
  WHERE NOT is_test
)
SELECT
  w.period_end::TIMESTAMP AS period_end, -- Last day of the 3-month window (2026-12-01 is the headline)
  w.period_open, -- Day before the window starts; opening MRR is measured on this date
  (w.j = 0) AS is_headline, -- TRUE for the quarter ending on as_of_date
  COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.start_date <= w.period_open AND (s.end_date IS NULL OR s.end_date > w.period_open)), 0)::BIGINT AS opening_mrr_cents, -- MRR in CENTS active on period_open
  COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.start_date > w.period_open AND s.start_date <= w.period_end), 0)::BIGINT AS new_mrr_cents, -- MRR in CENTS of subscriptions started in the window
  COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.end_date > w.period_open AND s.end_date <= w.period_end), 0)::BIGINT AS churned_mrr_cents, -- Revenue churn: MRR in CENTS of subscriptions whose end_date falls in the window
  COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.start_date <= w.period_end AND (s.end_date IS NULL OR s.end_date > w.period_end)), 0)::BIGINT AS closing_mrr_cents, -- MRR in CENTS active on period_end
  COUNT(*) FILTER (WHERE s.end_date > w.period_open AND s.end_date <= w.period_end)::INT AS churned_subscriptions, -- Subscriptions ended in the window
  (COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.end_date > w.period_open AND s.end_date <= w.period_end), 0)::NUMERIC
    / NULLIF(SUM(s.mrr_cents) FILTER (WHERE s.start_date <= w.period_open AND (s.end_date IS NULL OR s.end_date > w.period_open)), 0))::DOUBLE PRECISION AS revenue_churn_rate -- churned_mrr_cents / opening_mrr_cents (fraction, not percent)
FROM windows AS w
LEFT JOIN subs AS s ON TRUE
GROUP BY w.j, w.period_open, w.period_end
