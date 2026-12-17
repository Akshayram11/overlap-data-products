MODEL (
  name sales_gold.orders_fact,
  kind FULL,
  owner 'akshaychametmdcio',
  grains [order_id],
  description 'Order fact. One row per order with buyer region, test flag, gross amount, refunded amount and net revenue (all dollars). Refunds are netted against the original order (attributed to the order date). Test accounts are present but flagged (is_test); official revenue excludes them.',
  tags ('gold', 'fact', 'orders', 'revenue'),
  terms ('glossary.revenue', 'glossary.customer'),
  columns (
    order_id INTEGER,
    customer_id INTEGER,
    order_date TIMESTAMP,
    order_month TIMESTAMP,
    status TEXT,
    region TEXT,
    is_test BOOLEAN,
    gross_amount_dollars NUMERIC(12, 2),
    refunded_amount_dollars NUMERIC(12, 2),
    net_revenue_dollars NUMERIC(12, 2),
    is_refunded BOOLEAN,
    line_count INTEGER,
    units INTEGER
  ),
  column_descriptions (
    order_id = 'Order identifier (grain)',
    customer_id = 'Buyer account identifier',
    order_date = 'Order date (midnight timestamp)',
    order_month = 'First day of the order month',
    status = 'Order status: completed or shipped',
    region = 'Region of the buyer: north, south, east, west',
    is_test = 'True when the buyer is a test account; exclude for official figures',
    gross_amount_dollars = 'Order amount in dollars before refunds',
    refunded_amount_dollars = 'Sum of refunds against this order in dollars (0 when none)',
    net_revenue_dollars = 'Revenue in dollars = gross amount minus refunds',
    is_refunded = 'True when at least one refund exists for the order',
    line_count = 'Number of order lines',
    units = 'Total units across order lines'
  ),
  column_terms (
    net_revenue_dollars = ('glossary.revenue'),
    customer_id = ('glossary.customer')
  ),
  assertions (
    unique_values(columns := (order_id)),
    not_null(columns := (order_id, customer_id, order_date, net_revenue_dollars)),
    refund_not_above_order_amount,
    net_revenue_reconciles
  )
);

SELECT
  o.order_id,
  o.customer_id,
  o.order_date::TIMESTAMP AS order_date,
  date_trunc('month', o.order_date)::TIMESTAMP AS order_month,
  o.status,
  c.region,
  c.is_test,
  o.gross_amount_dollars,
  COALESCE(r.refunded_amount_dollars, 0)::NUMERIC(12, 2) AS refunded_amount_dollars,
  (o.gross_amount_dollars - COALESCE(r.refunded_amount_dollars, 0))::NUMERIC(12, 2) AS net_revenue_dollars,
  (r.order_id IS NOT NULL) AS is_refunded,
  COALESCE(i.line_count, 0)::INTEGER AS line_count,
  COALESCE(i.units, 0)::INTEGER AS units
FROM sales_silver.orders AS o
INNER JOIN sales_silver.customers AS c
  ON c.customer_id = o.customer_id
LEFT JOIN (
  SELECT order_id, SUM(refund_amount_dollars) AS refunded_amount_dollars
  FROM sales_silver.refunds
  GROUP BY order_id
) AS r
  ON r.order_id = o.order_id
LEFT JOIN (
  SELECT order_id, COUNT(*) AS line_count, SUM(quantity) AS units
  FROM sales_silver.order_items
  GROUP BY order_id
) AS i
  ON i.order_id = o.order_id;

AUDIT (
  name refund_not_above_order_amount,
  description "Refunds cannot exceed the order amount.",
  dimension validity,
);
SELECT *
FROM @this_model
WHERE refunded_amount_dollars > gross_amount_dollars;

AUDIT (
  name net_revenue_reconciles,
  description "Net revenue must equal gross minus refunded.",
  dimension accuracy,
);
SELECT *
FROM @this_model
WHERE net_revenue_dollars <> gross_amount_dollars - refunded_amount_dollars;
