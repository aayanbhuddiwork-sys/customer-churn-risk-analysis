# Customer Churn & Risk Segmentation Analysis

A SQL-driven analysis that segments 10,500 customers into risk tiers using purchase behavior and support ticket history — built to help a retention/marketing team prioritize who to focus on before they churn.

**Tech stack:** MySQL, SQL (Joins, Aggregations, Subqueries, CASE logic)

---

## Problem

A business has 10,500 customers. Some are loyal and buy regularly. Some have quietly gone inactive. Some are frustrated and raising support tickets. Instead of treating every customer the same, this project identifies **who is actually at risk of leaving**, so retention efforts can be targeted instead of blind.

## Data

Three related tables, generated to reflect realistic customer behavior:

| Table | Rows | Description |
|---|---|---|
| `customers` | 10,500 | Customer ID, signup date, region, product category, contract type |
| `transactions` | 142,003 | Purchase history — transaction date and amount |
| `support_tickets` | 21,766 | Support tickets raised, with resolution status |

## Approach

1. **Aggregation** — For every customer, calculated total spend, days since their last purchase, and total support tickets raised, using `LEFT JOIN`s across all three tables (so customers with zero purchases or zero tickets are still included, not dropped).
2. **Risk segmentation** — Applied `CASE` logic to classify each customer into **High / Medium / Low Risk**, based on purchase recency *and* support ticket volume together.
3. **Subqueries** — Since MySQL won't allow grouping directly on a column built from an aggregate function, the risk tier is computed in an inner query and then grouped/counted in an outer query — this pattern is used throughout the analysis.
4. **Churn-driver analysis** — Bucketed customers by ticket count and measured what % of each bucket ended up High Risk, to quantify how strong a churn signal support tickets really are.

## Key Findings

- **~2,600 customers (25% of the base)** fall into the **High Risk** tier.
- **Support ticket volume is a strong, early churn signal**: even customers with just **1–2 tickets** — not enough to be automatically flagged — had a **16.4%** chance of landing in High Risk anyway, purely from reduced activity.
- Customers with **3+ tickets** were consistently High Risk, confirming ticket volume as a reliable predictor worth monitoring proactively, not just after a customer goes fully inactive.

## Files

- [`schema.sql`](schema.sql) — Database and table creation
- [`analysis.sql`](analysis.sql) — Full analysis: aggregation, risk segmentation, subqueries, churn-driver breakdown
- [`data/`](data) — Source CSVs (customers, transactions, support_tickets)
- [`screenshots/`](screenshots) — Query results as run in MySQL Workbench

## Example output

**Risk tier distribution:**

| risk_tier | customer_count |
|---|---|
| Low Risk | 4,194 |
| Medium Risk | 2,112 |
| High Risk | 4,194 |

**Churn driver — ticket volume vs. risk:**

| ticket_bucket | customers | pct_high_risk |
|---|---|---|
| 0 tickets | 2,125 | 0.0% |
| 1–2 tickets | 5,001 | 16.4% |
| 3+ tickets | 3,374 | 100.0% |

---

*Built as a hands-on practice project to apply SQL joins, aggregation, and subquery logic to a realistic business problem.*
