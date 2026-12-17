MODEL (
  name sales_gold.customers,
  kind FULL,
  owner 'akshaychametmdcio',
  grains [customer_id],
  description 'Customers of the sales business. Customer = a buyer with at least one order (registered accounts that never ordered are NOT in this table). One row per customer with first and last order date, order counts, lifetime revenue and lifecycle flags as of the project variable as_of_date (2026-12-01). Active = at least one order in the 90 days up to and including as_of_date. Churned (official churn) = no order in those 90 days. Test accounts keep is_test = true and both is_active and is_churned are false for them, so they are excluded from customer, active and churn counts.',
  tags ('gold', 'dimension', 'customer', 'churn'),
  terms ('glossary.customer', 'glossary.churn', 'glossary.revenue'),
  columns (
    customer_id INTEGER,
    customer_name TEXT,
    email TEXT,
    region TEXT,
    signup_date TIMESTAMP,
    signup_month TIMESTAMP,
    first_order_date TIMESTAMP,
    last_order_date TIMESTAMP,
    order_count INTEGER,
    refunded_order_count INTEGER,
    lifetime_net_revenue_dollars NUMERIC(14, 2),
    days_since_last_order INTEGER,
    is_test BOOLEAN,
    is_active BOOLEAN,
    is_churned BOOLEAN
  ),
  column_descriptions (
    customer_id = 'Customer identifier (grain); equals the sales account id',
    customer_name = 'Display name',
    email = 'Email address (synthetic, example.test domain)',
    region = 'Sales region: north, south, east, west',
    signup_date = 'Account registration date',
    signup_month = 'First day of the signup month (cohort month)',
    first_order_date = 'Date of the first order',
    last_order_date = 'Date of the most recent order up to as_of_date',
    order_count = 'Number of orders placed (at least 1)',
    refunded_order_count = 'Number of orders with a refund',
    lifetime_net_revenue_dollars = 'Lifetime order amounts net of refunds, in dollars',
    days_since_last_order = 'Days between last order date and as_of_date',
    is_test = 'True for internal/test accounts; excluded from all official figures',
    is_active = 'True when the customer has an order in the 90 days up to and including as_of_date; always false for test accounts',
    is_churned = 'True when the customer has no order in the last 90 days up to as_of_date (official churn); always false for test accounts'
  ),
  column_terms (
    customer_id = ('glossary.customer'),
    is_active = ('glossary.customer'),
    is_churned = ('glossary.churn'),
    lifetime_net_revenue_dollars = ('glossary.revenue')
  ),
  assertions (
    unique_values(columns := (customer_id)),
    not_null(columns := (customer_id, first_order_date, last_order_date, order_count)),
    customers_have_orders,
    active_churned_mutually_exclusive
  )
);

SELECT
  c.customer_id,
  c.customer_name,
  c.email,
  c.region,
  c.signup_date::TIMESTAMP AS signup_date,
  date_trunc('month', c.signup_date)::TIMESTAMP AS signup_month,
  a.first_order_date::TIMESTAMP AS first_order_date,
  a.last_order_date::TIMESTAMP AS last_order_date,
  a.order_count::INTEGER AS order_count,
  a.refunded_order_count::INTEGER AS refunded_order_count,
  a.lifetime_net_revenue_dollars::NUMERIC(14, 2) AS lifetime_net_revenue_dollars,
  (CAST(@as_of_date AS DATE) - a.last_order_date::DATE)::INTEGER AS days_since_last_order,
  c.is_test,
  (NOT c.is_test AND a.last_order_date::DATE > CAST(@as_of_date AS DATE) - @churn_window_days) AS is_active,
  (NOT c.is_test AND a.last_order_date::DATE <= CAST(@as_of_date AS DATE) - @churn_window_days) AS is_churned
FROM sales_silver.customers AS c
INNER JOIN (
  SELECT
    customer_id,
    MIN(order_date) AS first_order_date,
    MAX(order_date) AS last_order_date,
    COUNT(*) AS order_count,
    COUNT(*) FILTER (WHERE is_refunded) AS refunded_order_count,
    SUM(net_revenue_dollars) AS lifetime_net_revenue_dollars
  FROM sales_gold.orders_fact
  GROUP BY customer_id
) AS a
  ON a.customer_id = c.customer_id;

AUDIT (
  name customers_have_orders,
  description "Every customer must have at least one order (Customer = buyer).",
  dimension consistency,
);
SELECT *
FROM @this_model
WHERE order_count < 1;

AUDIT (
  name active_churned_mutually_exclusive,
  description "A customer cannot be both active and churned.",
  dimension consistency,
);
SELECT *
FROM @this_model
WHERE is_active AND is_churned;
