MODEL (
  name sales_gold.monthly_summary,
  kind FULL,
  owner 'akshaychametmdcio',
  grains [month_start],
  description 'Monthly churn and revenue summary, test accounts excluded, amounts in dollars. One row per calendar month from 2025-01 to the month of as_of_date. Customer counts are point-in-time at period_end (month end, capped at as_of_date): customers_to_date = buyers with a first order on or before period_end; churned_customers = those with no order in the 90 days up to period_end; churn_rate = churned_customers / customers_to_date. The row for the as_of_date month (2026-12, period_end 2026-12-01) equals the official churn as of 2026-12-01. Revenue columns are flows for orders placed in the month (refunds netted against the original order month).',
  tags ('gold', 'summary', 'churn', 'revenue'),
  terms ('glossary.churn', 'glossary.revenue', 'glossary.customer'),
  columns (
    month_start TIMESTAMP,
    period_end TIMESTAMP,
    customers_to_date INTEGER,
    new_customers INTEGER,
    active_customers INTEGER,
    churned_customers INTEGER,
    churn_rate NUMERIC(8, 6),
    order_count INTEGER,
    gross_revenue_dollars NUMERIC(14, 2),
    refunded_dollars NUMERIC(14, 2),
    net_revenue_dollars NUMERIC(14, 2)
  ),
  column_descriptions (
    month_start = 'First day of the month (grain)',
    period_end = 'Last day of the month, capped at as_of_date; churn is measured as of this date',
    customers_to_date = 'Non-test customers with a first order on or before period_end',
    new_customers = 'Non-test customers whose first order falls in the month',
    active_customers = 'Customers with an order in the 90 days up to and including period_end',
    churned_customers = 'Customers with no order in the 90 days up to period_end (official churn)',
    churn_rate = 'churned_customers / customers_to_date',
    order_count = 'Non-test orders placed in the month',
    gross_revenue_dollars = 'Order amounts in dollars before refunds, orders placed in the month',
    refunded_dollars = 'Refunds in dollars against orders placed in the month',
    net_revenue_dollars = 'Revenue in dollars = gross minus refunds, orders placed in the month'
  ),
  assertions (
    unique_values(columns := (month_start)),
    not_null(columns := (month_start, customers_to_date, net_revenue_dollars)),
    summary_customer_counts_reconcile
  )
);

WITH months AS (
  SELECT
    m::TIMESTAMP AS month_start,
    LEAST(
      (m + INTERVAL '1 month' - INTERVAL '1 day')::DATE,
      CAST(@as_of_date AS DATE)
    ) AS period_end
  FROM (
    SELECT DISTINCT date_trunc('month', order_date)::DATE AS m
    FROM sales_silver.orders
    WHERE order_date >= DATE '2025-01-01'
      AND order_date <= CAST(@as_of_date AS DATE)
  ) AS g
),
buyers AS (
  SELECT customer_id, first_order_date::DATE AS first_order_date
  FROM sales_gold.customers
  WHERE NOT is_test
),
last_order AS (
  SELECT
    mo.month_start,
    o.customer_id,
    MAX(o.order_date::DATE) AS last_order_on_or_before
  FROM months AS mo
  INNER JOIN sales_gold.orders_fact AS o
    ON o.order_date::DATE <= mo.period_end
   AND NOT o.is_test
  GROUP BY mo.month_start, o.customer_id
),
customer_state AS (
  SELECT
    mo.month_start,
    COUNT(*) AS customers_to_date,
    COUNT(*) FILTER (WHERE lo.last_order_on_or_before > mo.period_end - @churn_window_days) AS active_customers,
    COUNT(*) FILTER (WHERE lo.last_order_on_or_before <= mo.period_end - @churn_window_days) AS churned_customers,
    COUNT(*) FILTER (WHERE date_trunc('month', b.first_order_date) = mo.month_start) AS new_customers
  FROM months AS mo
  INNER JOIN last_order AS lo
    ON lo.month_start = mo.month_start
  INNER JOIN buyers AS b
    ON b.customer_id = lo.customer_id
  GROUP BY mo.month_start
),
revenue AS (
  SELECT
    order_month AS month_start,
    COUNT(*) AS order_count,
    SUM(gross_amount_dollars) AS gross_revenue_dollars,
    SUM(refunded_amount_dollars) AS refunded_dollars,
    SUM(net_revenue_dollars) AS net_revenue_dollars
  FROM sales_gold.orders_fact
  WHERE NOT is_test
  GROUP BY order_month
)
SELECT
  mo.month_start,
  mo.period_end::TIMESTAMP AS period_end,
  COALESCE(cs.customers_to_date, 0)::INTEGER AS customers_to_date,
  COALESCE(cs.new_customers, 0)::INTEGER AS new_customers,
  COALESCE(cs.active_customers, 0)::INTEGER AS active_customers,
  COALESCE(cs.churned_customers, 0)::INTEGER AS churned_customers,
  COALESCE(cs.churned_customers::NUMERIC / NULLIF(cs.customers_to_date, 0), 0)::NUMERIC(8, 6) AS churn_rate,
  COALESCE(r.order_count, 0)::INTEGER AS order_count,
  COALESCE(r.gross_revenue_dollars, 0)::NUMERIC(14, 2) AS gross_revenue_dollars,
  COALESCE(r.refunded_dollars, 0)::NUMERIC(14, 2) AS refunded_dollars,
  COALESCE(r.net_revenue_dollars, 0)::NUMERIC(14, 2) AS net_revenue_dollars
FROM months AS mo
LEFT JOIN customer_state AS cs
  ON cs.month_start = mo.month_start
LEFT JOIN revenue AS r
  ON r.month_start = mo.month_start;

AUDIT (
  name summary_customer_counts_reconcile,
  description "Active plus churned customers must equal customers to date.",
  dimension consistency,
);
SELECT *
FROM @this_model
WHERE active_customers + churned_customers <> customers_to_date;
