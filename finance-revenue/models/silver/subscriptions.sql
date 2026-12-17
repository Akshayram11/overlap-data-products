MODEL (
  name fin_silver.subscriptions,
  kind FULL,
  grain subscription_id,
  description 'Cleaned subscriptions. One row per subscription. mrr_cents is in CENTS. end_date is the first day the subscription is no longer active (NULL while still running).',
  assertions (
    unique_values(columns := (subscription_id)),
    not_null(columns := (subscription_id, account_id, plan, mrr_cents, start_date))
  )
);

SELECT
  subscription_id, -- Subscription identifier
  account_id, -- Owning paying account (fin_silver.accounts)
  LOWER(TRIM(plan)) AS plan, -- Plan tier: basic, pro or enterprise
  mrr_cents, -- Monthly recurring revenue of the subscription in CENTS (divide by 100 for dollars)
  start_date, -- First day the subscription is active
  end_date -- First day the subscription is NOT active any more; NULL while active
FROM fin_src.subscriptions
