-- Cleaned staging of marketing campaigns. One row per campaign.
MODEL (
  name mkt_silver.campaigns,
  kind FULL,
  owner 'akshaychametmdcio',
  columns (
    campaign_id INT,
    name VARCHAR,
    channel VARCHAR,
    start_date DATE,
    end_date DATE,
    budget_dollars NUMERIC(12, 2)
  ),
  grain campaign_id,
  tags ('silver', 'marketing'),
  description 'Cleaned marketing campaigns.',
  assertions (
    unique_values(columns := (campaign_id)),
    not_null(columns := (campaign_id, name, channel, start_date, end_date))
  )
);

SELECT
  campaign_id::INT AS campaign_id, -- Campaign identifier
  TRIM(name) AS name, -- Campaign name
  LOWER(TRIM(channel)) AS channel, -- email, webinar, paid_search or social
  start_date::DATE AS start_date, -- First day of the campaign
  end_date::DATE AS end_date, -- Last day of the campaign
  budget_dollars::NUMERIC(12, 2) AS budget_dollars -- Campaign budget in dollars
FROM mkt_src.campaigns
