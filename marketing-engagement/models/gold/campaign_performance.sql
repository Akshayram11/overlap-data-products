-- Campaign performance. One row per campaign with touches and distinct contacts reached.
MODEL (
  name mkt_gold.campaign_performance,
  kind FULL,
  owner 'akshaychametmdcio',
  columns (
    campaign_id INT,
    name VARCHAR,
    channel VARCHAR,
    start_date DATE,
    end_date DATE,
    budget_dollars NUMERIC(12, 2),
    touches INT,
    sends INT,
    opens INT,
    clicks INT,
    contacts_reached INT
  ),
  grain campaign_id,
  tags ('gold', 'marketing'),
  description 'One row per campaign: touches by type and distinct contacts reached (test contacts included).',
  assertions (
    unique_values(columns := (campaign_id)),
    not_null(columns := (campaign_id, name, channel, touches, contacts_reached))
  )
);

SELECT
  k.campaign_id, -- Campaign identifier (grain)
  k.name, -- Campaign name
  k.channel, -- email, webinar, paid_search or social
  k.start_date, -- First day of the campaign
  k.end_date, -- Last day of the campaign
  k.budget_dollars, -- Budget in dollars
  COUNT(t.touch_id)::INT AS touches, -- All touches (sent + open + click)
  COUNT(t.touch_id) FILTER (WHERE t.touch_type = 'sent')::INT AS sends, -- Sent touches
  COUNT(t.touch_id) FILTER (WHERE t.touch_type = 'open')::INT AS opens, -- Open touches
  COUNT(t.touch_id) FILTER (WHERE t.touch_type = 'click')::INT AS clicks, -- Click touches
  COUNT(DISTINCT t.contact_id)::INT AS contacts_reached -- Distinct contacts reached by the campaign
FROM mkt_silver.campaigns AS k
LEFT JOIN mkt_silver.campaign_touches AS t ON t.campaign_id = k.campaign_id
GROUP BY k.campaign_id, k.name, k.channel, k.start_date, k.end_date, k.budget_dollars
