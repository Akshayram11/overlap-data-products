# finance-revenue

Vulcan data product (domain: finance) with synthetic data. All source data is created by the `before_all` statements in `config.yaml`; there are no seed files.

## Definitions

| Concept | Definition in this product |
|---|---|
| Customer | A paying ACCOUNT (900 accounts, 18 of them test accounts). |
| Revenue | Recognized revenue = invoiced amounts net of refunds, attributed to the invoice month. Stored and reported in CENTS. |
| MRR | Sum of `mrr_cents` of subscriptions active on `as_of_date` (2026-12-01). A subscription is active on day d if `start_date <= d` and (`end_date` is null or `end_date > d`). In CENTS. |
| Revenue churn (churned MRR) | `mrr_cents` of subscriptions whose `end_date` falls in the period. Month and quarter views. Headline: the quarter ending 2026-12-01 = window (2026-09-01, 2026-12-01]. |
| revenue_churn_rate | churned MRR / opening MRR of the period (fraction). |

Revenue churn is a different concept from customer churn (sales) and logo churn (marketing). Nothing here is called plain "churn".

Money is in CENTS everywhere (divide by 100 for dollars). Dollar views are separate, clearly named measures (`mrr_dollars`, `revenue_dollars`). Test accounts (`is_test`) are excluded from every measure by default. Data covers 2025-01-01 to 2026-12-01; `as_of_date` is the project variable in `config.yaml`.

## Tables

- `fin_src` (created by before_all): accounts (900), subscriptions (936), invoices (11215), payments (10677), refunds (398).
- `fin_silver`: accounts, subscriptions, invoices, payments, refunds, invoice_revenue (invoice net of refunds).
- `fin_gold`: accounts (current_mrr_cents, is_active, is_test), subscriptions, monthly_revenue (account x month), monthly_mrr_movement (opening/new/churned/closing per month), revenue_churn_quarterly (3-month windows ending 2026-12-01, 2026-09-01, ...).
- Semantic models: accounts, subscriptions, revenue, mrr_movement, revenue_churn_quarterly. Metrics: monthly_revenue_metric, revenue_churn_rate, churned_mrr_monthly.
- Checks: `dq/*-dq.yml`, model assertions, unit tests in `tests/`. Eval questions: `eval-questions.yaml`.

## Run locally

Requires Postgres at 127.0.0.1:55432 with database `finance_dev` (trust auth).

```
./local-dev/vulcan-local.sh plan --auto-apply
./local-dev/vulcan-local.sh test
./local-dev/vulcan-local.sh audit
```

The wrapper runs `vulcan --gateway local` and sets `DATAOS_SECRET_DIR` to `local-dev/secrets` (a credential-free stub for the depot `dataos://analyticspg`, which Vulcan resolves at config load even if unused) and `DATAOS_TENANT_ID=localdev`. The committed default gateway is the depot `dataos://analyticspg`.

Expected values: `python local-dev/eval_sql.py` (compares source SQL with gold tables).

## Caveats

- Amounts are in cents. Test accounts excluded by default; `monthly_mrr_movement` and `revenue_churn_quarterly` exclude them inside the table.
- The last month (2026-12) is partial, it ends on 2026-12-01.
- Some accounts have a second (win-back) subscription; a subscription end counts as revenue churn even if the account returns later.
- opening/closing MRR and rates are point-in-time or per-period; do not sum or average them across periods.
- Semantic queries could not be executed locally (the transpiler service is not available); measure definitions were checked against equivalent gold-table SQL.
