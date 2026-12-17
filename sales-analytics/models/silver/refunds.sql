MODEL (
  name sales_silver.refunds,
  kind FULL,
  owner 'akshaychametmdcio',
  grains [refund_id],
  description 'Cleaned refunds. One row per refund_id (at most one refund per order in this data). Amounts in dollars.',
  tags ('silver', 'staging', 'refunds'),
  terms ('glossary.revenue'),
  columns (
    refund_id INTEGER,
    order_id INTEGER,
    refund_date DATE,
    refund_amount_dollars NUMERIC(12, 2)
  ),
  column_descriptions (
    refund_id = 'Refund identifier',
    order_id = 'Refunded order identifier',
    refund_date = 'Date the refund was issued',
    refund_amount_dollars = 'Refunded amount in dollars'
  ),
  assertions (unique_values(columns := (refund_id)), not_null(columns := (refund_id, order_id)))
);

SELECT
  refund_id::INTEGER AS refund_id,
  order_id::INTEGER AS order_id,
  refund_date::DATE AS refund_date,
  amount_dollars::NUMERIC(12, 2) AS refund_amount_dollars
FROM sales_src.refunds
WHERE refund_date <= CAST(@as_of_date AS DATE)
