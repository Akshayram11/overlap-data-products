MODEL (
  name fin_silver.refunds,
  kind FULL,
  grain refund_id,
  description 'Cleaned refunds issued against invoices. Amounts in CENTS.',
  assertions (
    unique_values(columns := (refund_id)),
    not_null(columns := (refund_id, invoice_id, refund_date, amount_cents))
  )
);

SELECT
  refund_id, -- Refund identifier
  invoice_id, -- Invoice refunded
  refund_date, -- Date the refund was issued
  amount_cents -- Refunded amount in CENTS
FROM fin_src.refunds
