MODEL (
  name fin_silver.invoices,
  kind FULL,
  grain invoice_id,
  description 'Cleaned invoices. One row per monthly invoice of a subscription. amount_cents is in CENTS.',
  assertions (
    unique_values(columns := (invoice_id)),
    not_null(columns := (invoice_id, account_id, invoice_date, amount_cents))
  )
);

SELECT
  invoice_id, -- Invoice identifier
  account_id, -- Billed paying account
  invoice_date, -- Invoice date
  DATE_TRUNC('month', invoice_date)::DATE AS invoice_month, -- First day of the invoice month
  amount_cents -- Invoiced amount in CENTS
FROM fin_src.invoices
