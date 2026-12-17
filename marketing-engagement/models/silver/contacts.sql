-- Cleaned staging of marketing contacts. One row per contact (every person, leads included).
-- NOTE: test contacts (is_test = true) are KEPT here and in every downstream model.
MODEL (
  name mkt_silver.contacts,
  kind FULL,
  owner 'akshaychametmdcio',
  columns (
    contact_id INT,
    email VARCHAR,
    name VARCHAR,
    region VARCHAR,
    created_at TIMESTAMP,
    is_test BOOLEAN
  ),
  grain contact_id,
  tags ('silver', 'marketing'),
  description 'Cleaned marketing contacts (all 3,000 people, including leads and test contacts).',
  assertions (
    unique_values(columns := (contact_id)),
    not_null(columns := (contact_id, email, region, created_at))
  )
);

SELECT
  contact_id::INT AS contact_id, -- Contact identifier (equals the shared person number)
  LOWER(TRIM(email)) AS email, -- Normalised email address
  TRIM(name) AS name, -- Display name
  LOWER(TRIM(region)) AS region, -- north, south, east or west
  created_at::TIMESTAMP AS created_at, -- When the contact was created
  COALESCE(is_test, FALSE) AS is_test -- Test contact flag; NOT excluded by default in this product
FROM mkt_src.contacts
