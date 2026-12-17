# Overlap data products

Three synthetic Vulcan data products on one Postgres that overlap on Customer, Revenue and Churn but define them differently.

| Product | Domain | Customer means | Churn means | Revenue unit |
|---|---|---|---|---|
| sales-analytics | sales | buyer with at least one order | no order in 90 days (test accounts excluded) | dollars |
| marketing-engagement | marketing | any contact, leads included | logo churn: no login in 60 days (test contacts included) | none |
| finance-revenue | finance | paying account | revenue churn: MRR of ended subscriptions | cents |

All data is created by `before_all` in each `config.yaml`. Each product has an `eval-questions.yaml` with expected values and the SQL behind them. `infra/` holds the Postgres image, service and depot used on DataOS.
