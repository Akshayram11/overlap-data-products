import psycopg2, json
Q = {
 'rev_2026': """SELECT COALESCE(SUM(i.amount_cents),0) - COALESCE(SUM(r.refunded),0)
FROM fin_src.invoices i
JOIN fin_src.accounts a ON a.account_id = i.account_id AND NOT a.is_test
LEFT JOIN (SELECT invoice_id, SUM(amount_cents) AS refunded FROM fin_src.refunds GROUP BY invoice_id) r ON r.invoice_id = i.invoice_id
WHERE i.invoice_date >= DATE '2026-01-01' AND i.invoice_date <= DATE '2026-12-31'""",
 'mrr': """SELECT SUM(s.mrr_cents) FROM fin_src.subscriptions s JOIN fin_src.accounts a USING (account_id)
WHERE NOT a.is_test AND s.start_date <= DATE '2026-12-01' AND (s.end_date IS NULL OR s.end_date > DATE '2026-12-01')""",
 'churned_q': """SELECT SUM(s.mrr_cents) FROM fin_src.subscriptions s JOIN fin_src.accounts a USING (account_id)
WHERE NOT a.is_test AND s.end_date > DATE '2026-09-01' AND s.end_date <= DATE '2026-12-01'""",
 'opening_q': """SELECT SUM(s.mrr_cents) FROM fin_src.subscriptions s JOIN fin_src.accounts a USING (account_id)
WHERE NOT a.is_test AND s.start_date <= DATE '2026-09-01' AND (s.end_date IS NULL OR s.end_date > DATE '2026-09-01')""",
 'rate_q': """SELECT ROUND(SUM(s.mrr_cents) FILTER (WHERE s.end_date > DATE '2026-09-01' AND s.end_date <= DATE '2026-12-01')::numeric
  / SUM(s.mrr_cents) FILTER (WHERE s.start_date <= DATE '2026-09-01' AND (s.end_date IS NULL OR s.end_date > DATE '2026-09-01')), 6)
FROM fin_src.subscriptions s JOIN fin_src.accounts a USING (account_id) WHERE NOT a.is_test""",
 'accounts': "SELECT COUNT(*) FROM fin_src.accounts WHERE NOT is_test",
 'active_accounts': """SELECT COUNT(DISTINCT s.account_id) FROM fin_src.subscriptions s JOIN fin_src.accounts a USING (account_id)
WHERE NOT a.is_test AND s.start_date <= DATE '2026-12-01' AND (s.end_date IS NULL OR s.end_date > DATE '2026-12-01')""",
 'arpa_2026': """SELECT (SUM(net) / COUNT(DISTINCT account_id))::bigint FROM (
SELECT i.account_id, i.amount_cents - COALESCE(r.refunded,0) AS net
FROM fin_src.invoices i JOIN fin_src.accounts a ON a.account_id = i.account_id AND NOT a.is_test
LEFT JOIN (SELECT invoice_id, SUM(amount_cents) AS refunded FROM fin_src.refunds GROUP BY invoice_id) r ON r.invoice_id = i.invoice_id
WHERE i.invoice_date >= DATE '2026-01-01' AND i.invoice_date <= DATE '2026-12-31') x""",
 'rev_q3_2026': """SELECT SUM(i.amount_cents - COALESCE(r.refunded,0))
FROM fin_src.invoices i JOIN fin_src.accounts a ON a.account_id = i.account_id AND NOT a.is_test
LEFT JOIN (SELECT invoice_id, SUM(amount_cents) AS refunded FROM fin_src.refunds GROUP BY invoice_id) r ON r.invoice_id = i.invoice_id
WHERE i.invoice_date >= DATE '2026-07-01' AND i.invoice_date <= DATE '2026-09-30'""",
 'net_new_nov': """SELECT COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.start_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'),0)
 - COALESCE(SUM(s.mrr_cents) FILTER (WHERE s.end_date BETWEEN DATE '2026-11-01' AND DATE '2026-11-30'),0)
FROM fin_src.subscriptions s JOIN fin_src.accounts a USING (account_id) WHERE NOT a.is_test""",
}
G = {
 'rev_2026': "SELECT SUM(net_revenue_cents) FROM fin_gold.monthly_revenue WHERE NOT is_test AND revenue_year = 2026",
 'mrr': "SELECT SUM(subscription_mrr_cents) FROM fin_gold.subscriptions WHERE is_active AND NOT is_test",
 'churned_q': "SELECT SUM(subscription_mrr_cents) FROM fin_gold.subscriptions WHERE end_date IS NOT NULL AND NOT is_test AND churn_quarter_end = TIMESTAMP '2026-12-01'",
 'opening_q': "SELECT opening_mrr_cents FROM fin_gold.revenue_churn_quarterly WHERE is_headline",
 'rate_q': "SELECT ROUND(revenue_churn_rate::numeric, 6) FROM fin_gold.revenue_churn_quarterly WHERE is_headline",
 'accounts': "SELECT COUNT(DISTINCT account_id) FROM fin_gold.accounts WHERE NOT is_test",
 'active_accounts': "SELECT COUNT(DISTINCT account_id) FROM fin_gold.accounts WHERE NOT is_test AND is_active",
 'arpa_2026': "SELECT (SUM(net_revenue_cents) / COUNT(DISTINCT account_id))::bigint FROM fin_gold.monthly_revenue WHERE NOT is_test AND revenue_year = 2026",
 'rev_q3_2026': "SELECT SUM(net_revenue_cents) FROM fin_gold.monthly_revenue WHERE NOT is_test AND revenue_quarter = '2026-Q3'",
 'net_new_nov': "SELECT net_new_mrr_cents FROM fin_gold.monthly_mrr_movement WHERE month_start = TIMESTAMP '2026-11-01'",
}
c = psycopg2.connect(host='127.0.0.1', port=55432, user='postgres', dbname='finance_dev'); cur = c.cursor()
for k in Q:
    cur.execute(Q[k]); a = cur.fetchone()[0]; cur.execute(G[k]); b = cur.fetchone()[0]
    print(k, a, b, 'MATCH' if a == b else 'DIFF')
