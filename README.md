# Customer Churn & Risk Segmentation Analysis

A SQL-driven risk model that scores 10,500 customers as High, Medium or Low risk using purchase recency and support ticket history, built to help a retention/marketing team decide who to contact first.

**Tech stack:** MySQL, SQL (Joins, Aggregations, Subqueries, Views, CASE logic)

---

## Problem

A business has 10,500 customers. Some buy regularly, some have gone quiet, and some keep raising support tickets. Instead of treating every customer the same, this project flags the customers who look most at risk of leaving, so retention efforts can be targeted instead of blind.

## Data

Three related tables, generated to reflect realistic customer behavior (this is a generated dataset, not real company data):

| Table | Rows | Description |
|---|---|---|
| `customers` | 10,500 | Customer ID, signup date, region, product category, contract type |
| `transactions` | 142,003 | Purchase history: transaction date and amount |
| `support_tickets` | 21,766 | Support tickets raised, with resolution status |

## Approach

1. **Aggregation:** transactions (total spend, last purchase date) and support tickets (ticket count) are aggregated per customer in separate subqueries, so one table's rows are not multiplied by the other's.
2. **LEFT JOINs:** both summaries are joined to `customers` with `LEFT JOIN`, so customers with zero purchases or zero tickets are kept, not dropped.
3. **Fixed reference date:** days since last purchase is measured against the latest transaction date in the data (2026-08-06), not `CURDATE()`, so results do not change with the day the script is run.
4. **Risk segmentation:** `CASE` logic classifies each customer, and the result is saved as a view (`customer_risk`) that the summary queries reuse:
   - **High Risk:** no purchases, or last purchase more than 90 days ago, or 3+ support tickets
   - **Medium Risk:** last purchase more than 45 days ago, or 2 tickets
   - **Low Risk:** everyone else
5. **Breakdowns:** the risk tiers are counted, bucketed by ticket volume, and split by the reason a customer is High Risk.

## Key Findings

- **Risk tiers:** 4,194 customers (39.9%) are High Risk, 2,112 (20.1%) Medium and 4,194 (39.9%) Low.
- **What puts customers in High Risk:** 1,548 have 3+ tickets only, 1,249 are inactive 90+ days with 3+ tickets, 555 are inactive 90+ days only, and 842 have no purchases.
- **Ticket volume vs. risk:** all customers with 3+ tickets are High Risk by rule. Among customers with 1-2 tickets, 16.4% are High Risk because of inactivity or no purchases; with 0 tickets, 0.0%.
- **Limits:** the thresholds (90 and 45 days, 2 and 3 tickets) are rules I chose, and the data is generated, so this is a risk-scoring model and not a prediction of real churn. Customers with no purchases are all marked High Risk, which would also include brand-new signups in real data.

## Files

- [`schema.sql`](schema.sql): database and table creation
- [`analysis.sql`](analysis.sql): the risk view, tier summary, ticket-volume breakdown and High Risk reasons
- [`data/`](data): source CSVs (customers, transactions, support_tickets)
- [`screenshots/`](screenshots): query results as run in MySQL Workbench

## Example output

**Risk tier distribution:**

| risk_tier | customer_count | pct_of_customers |
|---|---|---|
| Low Risk | 4,194 | 39.9 |
| Medium Risk | 2,112 | 20.1 |
| High Risk | 4,194 | 39.9 |

**Ticket volume vs. risk tier:**

| ticket_bucket | customers | pct_high_risk |
|---|---|---|
| 0 tickets | 2,125 | 0.0% |
| 1-2 tickets | 5,001 | 16.4% |
| 3+ tickets | 3,374 | 100.0% |

**Why customers are High Risk:**

| high_risk_reason | customers |
|---|---|
| 3+ tickets | 1,548 |
| Inactive 90+ days and 3+ tickets | 1,249 |
| Inactive 90+ days | 555 |
| No purchases | 842 |

---

*Built as a hands-on practice project to apply SQL joins, aggregation, views and subquery logic to a realistic business problem.*
