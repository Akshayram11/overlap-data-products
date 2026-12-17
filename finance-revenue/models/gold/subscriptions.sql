MODEL (
  name fin_gold.subscriptions,
  kind FULL,
  grain subscription_id,
  description 'Subscriptions with account attributes and as_of_date status. One row per subscription. MRR is in CENTS. is_active is evaluated on the as_of_date project variable (2026-12-01). churn_quarter_end labels the 3-month revenue churn window ending on as_of_date (or 3-month steps before it) in which the subscription ended.',
  assertions (
    unique_values(columns := (subscription_id)),
    not_null(columns := (subscription_id, account_id, plan, subscription_mrr_cents, start_date, is_active, is_test)),
    accepted_values(column := plan, is_in := ('basic', 'pro', 'enterprise'))
  )
);

WITH windows AS (
  SELECT
    j,
    (@as_of_date::DATE - (3 * (j + 1)) * INTERVAL '1 month')::DATE AS window_open,
    (@as_of_date::DATE - (3 * j) * INTERVAL '1 month')::DATE AS window_close
  FROM (
    SELECT DENSE_RANK() OVER (ORDER BY m DESC) - 1 AS j
    FROM (
      SELECT DISTINCT DATE_TRUNC('month', invoice_date)::DATE AS m
      FROM fin_silver.invoices
      WHERE invoice_date <= @as_of_date::DATE
    ) AS mm
  ) AS jj
  WHERE j <= 6
)
SELECT
  s.subscription_id, -- Subscription identifier
  s.account_id, -- Owning paying account
  a.region, -- Account region
  a.is_test, -- TRUE for internal test accounts (excluded from every measure by default)
  s.plan, -- Plan tier: basic, pro or enterprise
  s.mrr_cents AS subscription_mrr_cents, -- Monthly recurring revenue of this subscription in CENTS (divide by 100 for dollars)
  s.start_date::TIMESTAMP AS start_date, -- First active day
  s.end_date::TIMESTAMP AS end_date, -- First day no longer active; NULL while active
  DATE_TRUNC('month', s.start_date)::TIMESTAMP AS start_month, -- Month of the start date
  DATE_TRUNC('month', s.end_date)::TIMESTAMP AS end_month, -- Month in which the subscription ended (revenue churn month)
  CASE WHEN s.end_date IS NULL THEN NULL ELSE EXTRACT(YEAR FROM s.end_date)::INT || '-Q' || EXTRACT(QUARTER FROM s.end_date)::INT END AS end_calendar_quarter, -- Calendar quarter in which the subscription ended, for example 2026-Q3
  w.window_close::TIMESTAMP AS churn_quarter_end, -- End date of the 3-month window ending on as_of_date in which the subscription ended (2026-12-01 is the headline quarter); NULL if not ended in the last 7 windows
  (s.start_date <= @as_of_date::DATE AND (s.end_date IS NULL OR s.end_date > @as_of_date::DATE)) AS is_active, -- TRUE if active on as_of_date (2026-12-01)
  (s.end_date IS NOT NULL AND s.end_date <= @as_of_date::DATE) AS is_ended -- TRUE if the subscription ended on or before as_of_date
FROM fin_silver.subscriptions AS s
JOIN fin_silver.accounts AS a ON a.account_id = s.account_id
LEFT JOIN windows AS w ON s.end_date > w.window_open AND s.end_date <= w.window_close
