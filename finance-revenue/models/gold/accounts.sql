MODEL (
  name fin_gold.accounts,
  kind FULL,
  grain account_id,
  description 'Paying accounts (the Customer of finance-revenue) with current MRR in CENTS as of as_of_date (2026-12-01). One row per account, including test accounts (is_test = TRUE, excluded from measures by default).',
  assertions (
    unique_values(columns := (account_id)),
    not_null(columns := (account_id, region, is_test, is_active, current_mrr_cents))
  )
);

WITH subs AS (
  SELECT
    account_id,
    COUNT(*) AS subscription_count,
    MIN(start_date) AS first_subscription_start,
    SUM(CASE WHEN is_active THEN subscription_mrr_cents ELSE 0 END)::BIGINT AS current_mrr_cents,
    BOOL_OR(is_active) AS is_active
  FROM fin_gold.subscriptions
  GROUP BY account_id
),
rev AS (
  SELECT account_id, SUM(revenue_cents)::BIGINT AS lifetime_revenue_cents
  FROM fin_silver.invoice_revenue
  GROUP BY account_id
)
SELECT
  a.account_id, -- Paying account identifier (the Customer in finance-revenue)
  a.legal_name, -- Legal name
  a.billing_email, -- Billing contact email
  a.region, -- Region: north, south, east or west
  a.is_test, -- TRUE for internal test accounts (excluded from every measure by default)
  a.opened_at::TIMESTAMP AS opened_at, -- Account opening date
  COALESCE(s.subscription_count, 0)::INT AS subscription_count, -- Number of subscriptions the account has had
  COALESCE(s.current_mrr_cents, 0)::BIGINT AS current_mrr_cents, -- MRR in CENTS of subscriptions active on as_of_date (2026-12-01)
  COALESCE(s.is_active, FALSE) AS is_active, -- TRUE if the account has an active subscription on as_of_date
  COALESCE(r.lifetime_revenue_cents, 0)::BIGINT AS lifetime_revenue_cents -- Recognized revenue (invoiced net of refunds) in CENTS since the account opened
FROM fin_silver.accounts AS a
LEFT JOIN subs AS s ON s.account_id = a.account_id
LEFT JOIN rev AS r ON r.account_id = a.account_id
