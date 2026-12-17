-- Login facts with contact attributes and recency flags relative to the as_of_date.
MODEL (
  name mkt_gold.logins,
  kind FULL,
  owner 'akshaychametmdcio',
  columns (
    login_id INT,
    contact_id INT,
    login_at TIMESTAMP,
    login_date DATE,
    days_before_as_of INT,
    in_last_30d BOOLEAN,
    in_last_60d BOOLEAN
  ),
  grain login_id,
  references (contact_id),
  tags ('gold', 'engagement'),
  description 'One row per login with days_before_as_of; in_last_30d / in_last_60d flags use the as_of_date project variable.',
  assertions (
    unique_values(columns := (login_id)),
    not_null(columns := (login_id, contact_id, login_at, login_date))
  )
);

SELECT
  login_id, -- Login identifier
  contact_id, -- Contact that logged in
  login_at, -- Login timestamp
  login_date, -- Login calendar date
  (CAST(@as_of_date AS DATE) - login_date)::INT AS days_before_as_of, -- Age of the login in days at as_of_date
  ((CAST(@as_of_date AS DATE) - login_date) < 30) AS in_last_30d, -- Login within the 30 days up to and including as_of_date
  ((CAST(@as_of_date AS DATE) - login_date) < 60) AS in_last_60d -- Login within the 60 days up to and including as_of_date
FROM mkt_silver.logins
