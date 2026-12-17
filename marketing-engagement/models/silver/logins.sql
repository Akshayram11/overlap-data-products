-- Cleaned staging of logins. One row per login event.
MODEL (
  name mkt_silver.logins,
  kind FULL,
  owner 'akshaychametmdcio',
  columns (
    login_id INT,
    contact_id INT,
    login_at TIMESTAMP,
    login_date DATE
  ),
  grain login_id,
  tags ('silver', 'engagement'),
  description 'Cleaned login events; only logins that belong to a known contact and are not after the as_of_date.',
  assertions (
    unique_values(columns := (login_id)),
    not_null(columns := (login_id, contact_id, login_at))
  )
);

SELECT
  l.login_id::INT AS login_id, -- Login identifier
  l.contact_id::INT AS contact_id, -- Contact that logged in
  l.login_at::TIMESTAMP AS login_at, -- When the login happened
  l.login_at::DATE AS login_date -- Calendar date of the login
FROM mkt_src.logins AS l
INNER JOIN mkt_src.contacts AS c ON c.contact_id = l.contact_id
WHERE l.login_at::DATE <= CAST(@as_of_date AS DATE)
