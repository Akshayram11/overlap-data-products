-- Cleaned staging of campaign touches (sent / open / click). One row per touch event.
MODEL (
  name mkt_silver.campaign_touches,
  kind FULL,
  owner 'akshaychametmdcio',
  columns (
    touch_id INT,
    contact_id INT,
    campaign_id INT,
    touched_at TIMESTAMP,
    touch_type VARCHAR
  ),
  grain touch_id,
  tags ('silver', 'marketing'),
  description 'Cleaned campaign touch events; only touches that belong to a known contact and campaign.',
  assertions (
    unique_values(columns := (touch_id)),
    not_null(columns := (touch_id, contact_id, campaign_id, touched_at, touch_type))
  )
);

SELECT
  t.touch_id::INT AS touch_id, -- Touch identifier
  t.contact_id::INT AS contact_id, -- Contact that was touched
  t.campaign_id::INT AS campaign_id, -- Campaign that produced the touch
  t.touched_at::TIMESTAMP AS touched_at, -- When the touch happened
  LOWER(TRIM(t.touch_type)) AS touch_type -- sent, open or click
FROM mkt_src.campaign_touches AS t
INNER JOIN mkt_src.contacts AS c ON c.contact_id = t.contact_id
INNER JOIN mkt_src.campaigns AS k ON k.campaign_id = t.campaign_id
