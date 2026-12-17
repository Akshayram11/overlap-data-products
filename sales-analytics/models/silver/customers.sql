MODEL (
  name sales_silver.customers,
  kind FULL,
  owner 'akshaychametmdcio',
  grains [customer_id],
  description 'Cleaned registered accounts (everyone who signed up, including accounts that never ordered). One row per customer_id. Not yet the business Customer: a Customer is a buyer with at least one order, see sales_gold.customers.',
  tags ('silver', 'staging', 'customer'),
  terms ('glossary.customer'),
  columns (
    customer_id INTEGER,
    customer_name TEXT,
    email TEXT,
    region TEXT,
    signup_date DATE,
    is_test BOOLEAN
  ),
  column_descriptions (
    customer_id = 'Account identifier (person number 1..1500)',
    customer_name = 'Display name',
    email = 'Lower-cased, trimmed email address',
    region = 'Sales region: north, south, east or west',
    signup_date = 'Date the account was registered',
    is_test = 'True for internal/test accounts (every 50th person); excluded from customer, churn and revenue figures'
  ),
  assertions (unique_values(columns := (customer_id)), not_null(columns := (customer_id, email, region, signup_date)))
);

SELECT
  customer_id::INTEGER AS customer_id,
  name AS customer_name,
  lower(trim(email)) AS email,
  lower(trim(region)) AS region,
  signup_date::DATE AS signup_date,
  COALESCE(is_test, FALSE) AS is_test
FROM sales_src.customers
