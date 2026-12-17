# marketing-engagement

Synthetic marketing engagement data product (domain `marketing`, Vulcan, Postgres). It is one of three
products that deliberately overlap on the business concepts **Customer**, **Revenue** and **Churn** but define
them differently (the other two are the sales and finance products). All data is synthetic and is created
entirely by the `before_all` statements in `config.yaml`. Data covers 2025-01-01 to 2026-12-01.

## What this product defines

| Concept | Definition in THIS product |
|---|---|
| Customer | A marketing **contact**: all 3,000 people, including leads who never bought and test contacts. |
| Active (`is_active`, `active_contacts`) | At least one login in the 30 days up to and including `as_of_date` (login date > as_of_date - 30). |
| Lapsed / churned user (`is_churned_user`, `churned_users`) | At least one login ever AND no login in the last 60 days (last login date <= as_of_date - 60). This is **LOGO churn**. |
| `logo_churn_rate` | `churned_users` / contacts with at least one login ever. |
| Revenue | Not defined here (this product has no revenue). |
| Churn (official / business) | **Not defined here.** Nothing is named plain "churn": logo churn is a different concept from the business's official churn. |

`as_of_date` is the project variable `2026-12-01` (`variables.as_of_date` in `config.yaml`). `current_date` and
`now()` are never used.

### CAVEATS (read before comparing with the other products)

* **Test contacts are NOT excluded by default.** 60 of the 3,000 contacts are test contacts (`is_test = true`,
  person number divisible by 50). They are counted in every measure. The sales and finance products exclude them.
  Filter `is_test = false` (segment `contacts.non_test_contacts`) to align.
* Leads and contacts who never logged in are customers here; they are neither active nor churned.
* Logo churn is not revenue churn and not the official churn; do not use it to answer official churn questions.
* 30 day activity window, 60 day lapse window, both ending at `as_of_date`. Contacts with a last login 30-59 days
  before `as_of_date` are neither active nor churned ("cooling").

## Source data (created by `before_all`, schema `mkt_src`)

Population: person n = 1..3000; `email = 'person' || lpad(n,4,'0') || '@example.test'`;
`region = (ARRAY['north','south','east','west'])[1 + (n % 4)]`; `is_test = (n % 50 = 0)`; name `Contact n`.
All values are derived deterministically from `generate_series` and `md5` of the ids (no `random()`).

| Table | Rows | Notes |
|---|---|---|
| `mkt_src.contacts` | 3,000 | contact_id, email, name, region, created_at, is_test |
| `mkt_src.campaigns` | 12 | campaign_id, name, channel (email/webinar/paid_search/social), start_date, end_date, budget_dollars |
| `mkt_src.campaign_touches` | 11,208 | touch_id, contact_id, campaign_id, touched_at, touch_type (sent 6,279 / open 3,704 / click 1,225) |
| `mkt_src.logins` | 35,538 | login_id, contact_id, login_at |

Login profile per contact (hash based): 15% never log in, 25% lapsed (last login 65+ days before as_of_date),
15% cooling (35-55 days), 45% active (0-25 days). Seeds run only when the table is empty, so `before_all` is idempotent.

Every schema this product creates starts with `mkt_` (all three products share one Postgres database):
`mkt_src`, `mkt_silver`, `mkt_gold`, `mkt_physical` (physical tables, via `physical_schema_mapping`),
`mkt_vulcan_state` (Vulcan state), plus `<schema>__<env>` for non-prod environments.

## Models

| Layer | Model | Grain |
|---|---|---|
| silver | `mkt_silver.contacts`, `campaigns`, `campaign_touches`, `logins` | contact_id / campaign_id / touch_id / login_id |
| gold | `mkt_gold.contacts` (last_login_at, login counts, is_active, is_churned_user, is_test) | contact_id |
| gold | `mkt_gold.logins` (30/60 day flags) | login_id |
| gold | `mkt_gold.campaign_touches` (touch + campaign attributes) | touch_id |
| gold | `mkt_gold.campaign_performance` (touches, distinct contacts reached) | campaign_id |

Semantic layer (`models/semantics`): `contacts`, `logins`, `touches`, `campaigns`, with joins
contacts -> logins (one_to_many), contacts -> touches (one_to_many), touches -> campaigns (many_to_one) and the reciprocal
edges (marked `skip_for_bi`). Measures: `contact_count`, `active_contacts`, `ever_logged_in_contacts`, `churned_users`,
`logo_churn_rate`, `avg_logins_per_contact`, `touches`, `reached_contacts`, `campaigns_count`, ...
Segments: `only_active_contacts`, `only_churned_users`, `non_test_contacts` (segment names must differ from measure
names). Metrics (`models/metrics`): `logo_churn_rate`, `active_contacts_snapshot`. DQ: `dq/*-dq.yml`. Unit tests: `tests/`.
`eval-questions.yaml` holds 8 questions with expected values and the SQL used.

Expected values as of 2026-12-01: contacts 3,000; ever logged in 2,541; active 1,332; cooling 474; churned_users 735;
never logged in 459; logo_churn_rate 0.289256; test contacts 60; average logins per contact 11.846.

## Run locally

Prerequisite: Postgres on 127.0.0.1:55432 (trust auth), database `marketing_dev`.

```bash
./run-local.sh test                                  # unit tests (DuckDB, no database needed)
./run-local.sh plan --auto-apply --no-prompts        # before_all, models, DQ checks
./run-local.sh audit                                 # model assertions
./run-local.sh run --ignore-cron                     # later runs (nothing to do if already up to date)
./run-local.sh plan --restate-model "mkt_gold.*" --auto-apply --no-prompts   # force models + DQ to re-run
```

`run-local.sh` is `vulcan --gateway local ...` with `DATAOS_SECRET_DIR=./local-depot` and `DATAOS_TENANT_ID=local`.
Reason: the committed `default` gateway is the depot `dataos://analyticspg`, and Vulcan resolves a depot at config
load (it reads `$DATAOS_SECRET_DIR/analyticspg_config.yaml`), even when the `local` gateway is the one in use.
`local-depot/analyticspg_config.yaml` is a stub that points to the local Postgres (no password, no credentials).
Always use the venv binary `/Users/akshaychame/.local/share/vulcan-venv/bin/vulcan`.

Limitations found: the semantic layer cannot be queried locally because `vulcan transpile` needs the Transpiler
service (docker); expected values were computed with SQL against the gold tables that back the semantic models. Avoid
the `%` operator in DQ SQL (this Vulcan version doubles it and the query fails); use `MOD()` or integer division instead
in dq files (before_all and models are not affected).
