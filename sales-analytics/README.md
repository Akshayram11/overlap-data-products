# sales-analytics

Vulcan data product for the **sales** domain (`alignment: source_aligned`, version 1.0.0). All data is synthetic and
is created entirely by the `before_all` statements in `config.yaml` (no seed files). Data covers 2025-01-01 to
2026-12-01. The project variable `as_of_date = 2026-12-01` is used everywhere; `current_date` / `now()` are never used.

## Definitions this product owns

| Concept | Definition in this product |
|---|---|
| **Customer** | A buyer with at least one order. Registered accounts that never ordered are not customers. Test accounts are excluded from every figure. |
| **Active customer** | A customer with at least one order in the 90 days up to and including `as_of_date` (2026-09-03 .. 2026-12-01). |
| **Churn** (the official churn of the business) | A customer with **no order in the last 90 days** up to `as_of_date`, test accounts excluded. `churn_rate = churned_customers / customers with at least one order (non test)`. |
| **Revenue** | Order amounts **net of refunds**, in **dollars**, test accounts excluded. Refunds are netted against the original order (order date). |

Average order value = revenue (net of refunds) / number of orders, test accounts excluded.

## Source tables (schema `sales_src`, created by `before_all`)

| Table | Rows | Grain |
|---|---|---|
| `customers` | 1500 | customer_id (persons 1..1500; every 50th is a test account; email `personNNNN@example.test`; region from `n % 4`) |
| `orders` | 8822 | order_id (1 to 12 orders per ordering customer; 115 customers never order) |
| `order_items` | 17609 | order_item_id (order amounts are the sum of their lines) |
| `refunds` | 537 | refund_id (about 6 percent of orders, partial or full) |

`before_all` is idempotent: `CREATE SCHEMA/TABLE IF NOT EXISTS`, and rows are inserted only when the table is empty.
Rows come from `generate_series` and `hashtext`/modulo expressions (never `random()`), so every run yields identical data.
Every schema starts with `sales_`: `sales_src`, `sales_silver`, `sales_gold` (Vulcan's own physical schema, used only with
virtual data environments, is mapped to `sales_physical`).

## Models

- Silver (`sales_silver`): `customers`, `orders`, `order_items`, `refunds` (cleaned staging, one row per key).
- Gold (`sales_gold`):
  - `customers` (grain customer_id): buyers only, with first/last order date, order counts, lifetime net revenue,
    `is_test`, `is_active`, `is_churned` (both flags are false for test accounts).
  - `orders_fact` (grain order_id): region, gross, refunded and net revenue in dollars, test flag.
  - `monthly_summary` (grain month): point-in-time churn at each month end plus monthly revenue. The 2026-12 row
    (period end 2026-12-01) equals the official churn.
- Semantic layer (`models/semantics`): `customers` (one_to_many `orders`), `orders` (many_to_one `customers`),
  `monthly_summary`. Measures: `customer_count`, `active_customers`, `churned_customers`, `churn_rate`, `revenue`,
  `gross_revenue`, `refunded_amount`, `order_count`, `average_order_value`. Segments on customers are named
  `active_customers_only` and `churned_customers_only` (Vulcan forbids a segment sharing a name with a measure).
  Every semantic model has `ai_context` (instructions, synonyms such as accounts/buyers and attrition/lost customers, caveats)
  and glossary terms (`glossary.customer`, `glossary.churn`, `glossary.revenue`).
- Metric (`models/metrics/churn_rate.yml`): `churn_rate`, time axis = first-order cohort month.
- Quality: assertions in the model files, DQ checks in `dq/*.yml` (35 checks), unit tests in `tests/`.

## Run locally

Prerequisites: the local dev Postgres on 127.0.0.1:55432 with database `sales_dev` (trust auth, no password).
Use the venv CLI by full path (`/Users/akshaychame/.local/share/vulcan-venv/bin/vulcan`).

```bash
cd sales-analytics
./run-local.sh plan --auto-apply            # creates sales_src data (before_all), builds silver and gold, runs DQ
./run-local.sh test                         # unit tests
./run-local.sh audit                        # assertions
./run-local.sh run --execution-time "2026-12-22 00:00:00" --end 2026-12-22   # scheduled run incl. DQ
```

`run-local.sh` is equivalent to:

```bash
export DATAOS_SECRET_DIR=$PWD/local-secrets DATAOS_TENANT_ID=local
vulcan --gateway local plan --auto-apply
```

Why the env vars: `config.yaml` keeps `default` = `{type: depot, address: dataos://analyticspg}` (what the deployed product uses).
Vulcan resolves **every** gateway when it loads the config, even when `--gateway local` is given, and a depot gateway reads
`$DATAOS_SECRET_DIR/analyticspg_config.yaml`. `local-secrets/analyticspg_config.yaml` is a credential-free stand-in so the file loads
on a laptop; in DataOS the real secret mount is used. `DATAOS_TENANT_ID` is required by the CLI (any value locally).
The local gateway port can be overridden with `SALES_PG_PORT` (default 55432).

## Evaluation questions

`eval-questions.yaml` has 9 business questions with expected values and the exact SQL used. Each value is cross-checked with
a second query computed directly from `sales_src`.

## Caveats

- Test accounts (30) and never-ordering accounts (115) are excluded from Customer, churn and revenue.
- Churn is a point-in-time status as of 2026-12-01, not a flow; do not sum or average churn rate across groups or months.
- All amounts are dollars. Revenue attributes refunds to the original order date, not the refund date.
- The semantic layer was validated by `vulcan plan` but not queried live (the semantic transpiler service is not available locally);
  expected values were computed with SQL equivalent to each measure definition.
- DQ queries (`unexpected_rows_expectation`) must avoid the `%` operator and table aliases on the checked table in this Vulcan version.
