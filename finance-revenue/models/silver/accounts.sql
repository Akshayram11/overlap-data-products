MODEL (
  name fin_silver.accounts,
  kind FULL,
  grain account_id,
  description 'Cleaned paying accounts (the Customer of the finance-revenue product). One row per account. Includes test accounts; filter is_test downstream.',
  assertions (
    unique_values(columns := (account_id)),
    not_null(columns := (account_id, region, is_test, opened_at))
  )
);

SELECT
  account_id, -- Paying account identifier (one account = one Customer in finance-revenue)
  TRIM(legal_name) AS legal_name, -- Legal name of the paying account
  LOWER(TRIM(billing_email)) AS billing_email, -- Billing contact email, lower-cased
  LOWER(TRIM(region)) AS region, -- Sales region: north, south, east or west
  COALESCE(is_test, FALSE) AS is_test, -- TRUE for internal test accounts; excluded from every measure by default
  opened_at -- Date the account was opened (equals the start of its first subscription)
FROM fin_src.accounts
