MODEL (
  name sales_silver.order_items,
  kind FULL,
  owner 'akshaychametmdcio',
  grains [order_item_id],
  description 'Cleaned order lines with line amount in dollars. One row per order_item_id.',
  tags ('silver', 'staging', 'orders'),
  columns (
    order_item_id INTEGER,
    order_id INTEGER,
    product_name TEXT,
    quantity INTEGER,
    unit_price_dollars NUMERIC(12, 2),
    line_amount_dollars NUMERIC(14, 2)
  ),
  column_descriptions (
    order_item_id = 'Order line identifier',
    order_id = 'Parent order identifier',
    product_name = 'Product sold',
    quantity = 'Units on the line',
    unit_price_dollars = 'Unit price in dollars',
    line_amount_dollars = 'quantity x unit price, in dollars'
  ),
  assertions (unique_values(columns := (order_item_id)), not_null(columns := (order_item_id, order_id)))
);

SELECT
  order_item_id::INTEGER AS order_item_id,
  order_id::INTEGER AS order_id,
  product_name,
  quantity::INTEGER AS quantity,
  unit_price_dollars::NUMERIC(12, 2) AS unit_price_dollars,
  (quantity * unit_price_dollars)::NUMERIC(14, 2) AS line_amount_dollars
FROM sales_src.order_items
