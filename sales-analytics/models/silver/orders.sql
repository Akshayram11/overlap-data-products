MODEL (
  name sales_silver.orders,
  kind FULL,
  owner 'akshaychametmdcio',
  grains [order_id],
  description 'Cleaned orders. One row per order_id. Amounts are in dollars. Every order counts (statuses completed and shipped).',
  tags ('silver', 'staging', 'orders'),
  terms ('glossary.revenue'),
  columns (
    order_id INTEGER,
    customer_id INTEGER,
    order_date DATE,
    status TEXT,
    gross_amount_dollars NUMERIC(12, 2)
  ),
  column_descriptions (
    order_id = 'Order identifier',
    customer_id = 'Buyer account identifier',
    order_date = 'Date the order was placed',
    status = 'Order status: completed or shipped',
    gross_amount_dollars = 'Order amount in dollars before refunds'
  ),
  assertions (unique_values(columns := (order_id)), not_null(columns := (order_id, customer_id, order_date, gross_amount_dollars)))
);

SELECT
  order_id::INTEGER AS order_id,
  customer_id::INTEGER AS customer_id,
  order_date::DATE AS order_date,
  lower(trim(status)) AS status,
  amount_dollars::NUMERIC(12, 2) AS gross_amount_dollars
FROM sales_src.orders
WHERE order_date <= CAST(@as_of_date AS DATE)
