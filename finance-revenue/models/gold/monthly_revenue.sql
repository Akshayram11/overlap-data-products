MODEL (
  name fin_gold.monthly_revenue,
  kind FULL,
  grains (revenue_month, account_id),
  description 'Recognized revenue per paying account per invoice month, in CENTS. Revenue = invoiced amount net of refunds, attributed to the invoice month. Includes test accounts (is_test); measures exclude them by default.',
  assertions (
    unique_combination_of_columns(columns := (revenue_month, account_id)),
    not_null(columns := (revenue_month, account_id, net_revenue_cents, is_test))
  )
);

SELECT
  DATE_TRUNC('month', r.invoice_date)::TIMESTAMP AS revenue_month, -- First day of the invoice month
  EXTRACT(YEAR FROM r.invoice_date)::INT || '-Q' || EXTRACT(QUARTER FROM r.invoice_date)::INT AS revenue_quarter, -- Calendar quarter of the invoice month, for example 2026-Q3
  EXTRACT(YEAR FROM r.invoice_date)::INT AS revenue_year, -- Calendar year of the invoice month
  r.account_id, -- Paying account
  a.region, -- Account region
  a.is_test, -- TRUE for internal test accounts
  COUNT(*)::INT AS invoice_count, -- Invoices issued in the month
  SUM(r.invoiced_cents)::BIGINT AS invoiced_amount_cents, -- Gross invoiced amount in CENTS
  SUM(r.refunded_cents)::BIGINT AS refunded_amount_cents, -- Refunds against these invoices in CENTS
  SUM(r.revenue_cents)::BIGINT AS net_revenue_cents -- Recognized revenue in CENTS = invoiced - refunded
FROM fin_silver.invoice_revenue AS r
JOIN fin_silver.accounts AS a ON a.account_id = r.account_id
GROUP BY 1, 2, 3, 4, 5, 6
