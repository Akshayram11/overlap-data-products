-- Campaign touches enriched with campaign attributes. One row per touch.
MODEL (
  name mkt_gold.campaign_touches,
  kind FULL,
  owner 'akshaychametmdcio',
  columns (
    touch_id INT,
    contact_id INT,
    campaign_id INT,
    campaign_name VARCHAR,
    channel VARCHAR,
    touched_at TIMESTAMP,
    touched_date DATE,
    touch_type VARCHAR
  ),
  grain touch_id,
  references (contact_id, campaign_id),
  tags ('gold', 'marketing'),
  description 'One row per campaign touch with campaign name, channel and the touched contact region.',
  assertions (
    unique_values(columns := (touch_id)),
    not_null(columns := (touch_id, contact_id, campaign_id, touched_at, touch_type)),
    accepted_values(column := touch_type, is_in := ('sent', 'open', 'click'))
  )
);

SELECT
  t.touch_id, -- Touch identifier (grain)
  t.contact_id, -- Contact touched
  t.campaign_id, -- Campaign
  k.name AS campaign_name, -- Campaign name
  k.channel, -- Campaign channel
  t.touched_at, -- When the touch happened
  t.touched_at::DATE AS touched_date, -- Date of the touch
  t.touch_type -- sent, open or click
FROM mkt_silver.campaign_touches AS t
INNER JOIN mkt_silver.campaigns AS k ON k.campaign_id = t.campaign_id
