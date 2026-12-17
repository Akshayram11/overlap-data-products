MODEL (
  name fin_silver.payments,
  kind FULL,
  grain payment_id,
  description 'Cleaned payments received against invoices. Amounts in CENTS. Payments are cash events and are NOT used for revenue.',
  assertions (
    unique_values(columns := (payment_id)),
    not_null(columns := (payment_id, invoice_id, paid_at, amount_cents))
  )
);

SELECT
  payment_id, -- Payment identifier
  invoice_id, -- Invoice paid
  paid_at, -- Date the payment was received
  amount_cents -- Paid amount in CENTS
FROM fin_src.payments
