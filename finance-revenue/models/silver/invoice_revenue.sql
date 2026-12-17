MODEL (
  name fin_silver.invoice_revenue,
  kind FULL,
  grain invoice_id,
  description 'Recognized revenue per invoice: invoiced amount net of refunds, in CENTS. Revenue is attributed to the invoice month.',
  assertions (
    unique_values(columns := (invoice_id)),
    not_null(columns := (invoice_id, account_id, revenue_cents))
  )
);

WITH refunded AS (
  SELECT invoice_id, SUM(amount_cents) AS refunded_cents
  FROM fin_silver.refunds
  GROUP BY invoice_id
)
SELECT
  i.invoice_id, -- Invoice identifier
  i.account_id, -- Billed paying account
  i.invoice_date, -- Invoice date
  i.invoice_month, -- First day of the invoice month
  i.amount_cents AS invoiced_cents, -- Gross invoiced amount in CENTS
  COALESCE(r.refunded_cents, 0)::BIGINT AS refunded_cents, -- Refunded amount in CENTS
  (i.amount_cents - COALESCE(r.refunded_cents, 0))::BIGINT AS revenue_cents -- Recognized revenue in CENTS = invoiced - refunded
FROM fin_silver.invoices AS i
LEFT JOIN refunded AS r ON r.invoice_id = i.invoice_id
