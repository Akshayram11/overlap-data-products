-- Marketing contacts with login engagement and logo-churn flags as of the as_of_date variable.
-- Customer in this product = CONTACT (all 3,000 people including leads who never bought).
-- Active = at least one login in the 30 days up to and including as_of_date.
-- Churned user (LOGO churn) = at least one login ever AND no login in the last 60 days.
-- This is NOT revenue churn and NOT the business's official churn.
-- Test contacts are NOT excluded (the sales and finance products do exclude them).
MODEL (
  name mkt_gold.contacts,
  kind FULL,
  owner 'akshaychametmdcio',
  columns (
    contact_id INT,
    email VARCHAR,
    name VARCHAR,
    region VARCHAR,
    created_at TIMESTAMP,
    created_month DATE,
    is_test BOOLEAN,
    first_login_at TIMESTAMP,
    last_login_at TIMESTAMP,
    login_count INT,
    logins_last_30d INT,
    logins_last_60d INT,
    has_ever_logged_in BOOLEAN,
    is_active BOOLEAN,
    is_churned_user BOOLEAN,
    days_since_last_login INT,
    touch_count INT,
    campaigns_reached INT,
    as_of_ts TIMESTAMP
  ),
  grain contact_id,
  tags ('gold', 'marketing', 'engagement'),
  description 'One row per marketing contact with last_login_at, login counts, is_active, is_churned_user and is_test. Includes test contacts and leads.',
  assertions (
    unique_values(columns := (contact_id)),
    not_null(columns := (contact_id, email, region, is_active, is_churned_user, is_test)),
    accepted_values(column := region, is_in := ('north', 'south', 'east', 'west'))
  )
);

WITH login_stats AS (
  SELECT
    contact_id,
    MIN(login_at) AS first_login_at,
    MAX(login_at) AS last_login_at,
    COUNT(*) AS login_count,
    COUNT(*) FILTER (WHERE in_last_30d) AS logins_last_30d,
    COUNT(*) FILTER (WHERE in_last_60d) AS logins_last_60d
  FROM mkt_gold.logins
  GROUP BY contact_id
), touch_stats AS (
  SELECT contact_id, COUNT(*) AS touch_count, COUNT(DISTINCT campaign_id) AS campaigns_reached
  FROM mkt_silver.campaign_touches
  GROUP BY contact_id
)
SELECT
  c.contact_id, -- Contact identifier (grain)
  c.email, -- Contact email
  c.name, -- Contact name
  c.region, -- north, south, east or west
  c.created_at, -- When the contact was created
  DATE_TRUNC('month', c.created_at)::DATE AS created_month, -- Month the contact was created
  c.is_test, -- Test contact flag (NOT excluded by default)
  ls.first_login_at, -- First login ever (NULL if never logged in)
  ls.last_login_at, -- Most recent login (NULL if never logged in)
  COALESCE(ls.login_count, 0)::INT AS login_count, -- Logins ever
  COALESCE(ls.logins_last_30d, 0)::INT AS logins_last_30d, -- Logins in the 30 days up to as_of_date
  COALESCE(ls.logins_last_60d, 0)::INT AS logins_last_60d, -- Logins in the 60 days up to as_of_date
  (ls.contact_id IS NOT NULL) AS has_ever_logged_in, -- At least one login ever
  COALESCE(ls.logins_last_30d, 0) > 0 AS is_active, -- Active: login in last 30 days
  (ls.contact_id IS NOT NULL AND COALESCE(ls.logins_last_60d, 0) = 0) AS is_churned_user, -- LOGO churn: logged in before, none in last 60 days
  (CAST(@as_of_date AS DATE) - ls.last_login_at::DATE)::INT AS days_since_last_login, -- Days between last login and as_of_date
  COALESCE(ts.touch_count, 0)::INT AS touch_count, -- Campaign touches received
  COALESCE(ts.campaigns_reached, 0)::INT AS campaigns_reached, -- Distinct campaigns that reached the contact
  CAST(@as_of_date AS TIMESTAMP) AS as_of_ts -- Snapshot timestamp (as_of_date)
FROM mkt_silver.contacts AS c
LEFT JOIN login_stats AS ls ON ls.contact_id = c.contact_id
LEFT JOIN touch_stats AS ts ON ts.contact_id = c.contact_id
