-- ============================================================
-- Customer Churn & Risk Segmentation Analysis
-- Run this after schema.sql and after loading the 3 CSVs
-- from /data into their matching tables.
--
-- Note: recency is measured against the LATEST transaction date
-- in the dataset (not CURDATE()), so the results do not change
-- depending on the day the script is run.
-- ============================================================

USE churn_analysis;


-- ----------------------------------------------------------
-- Reference date used for "days since last purchase"
-- ----------------------------------------------------------

SELECT MAX(transaction_date) AS latest_transaction_date
FROM transactions;


-- ----------------------------------------------------------
-- Per-customer spend and purchase recency
-- (aggregation: SUM, MAX, GROUP BY)
-- ----------------------------------------------------------

SELECT customer_id,
       SUM(amount) AS total_spent,
       MAX(transaction_date) AS last_purchase,
       DATEDIFF((SELECT MAX(transaction_date) FROM transactions),
                MAX(transaction_date)) AS days_since_last_purchase
FROM transactions
GROUP BY customer_id;


-- ----------------------------------------------------------
-- Full risk model, saved as a view.
-- Transactions and tickets are aggregated SEPARATELY (in
-- subqueries) before joining, so one table's rows are not
-- multiplied by the other's. Customers with zero transactions
-- or zero tickets are kept (LEFT JOIN).
--
-- Rules:
--   High Risk   : no purchases, OR last purchase > 90 days ago,
--                 OR 3+ support tickets
--   Medium Risk : last purchase > 45 days ago, OR 2 tickets
--   Low Risk    : everyone else
-- ----------------------------------------------------------

CREATE OR REPLACE VIEW customer_risk AS
SELECT
    c.customer_id,
    COALESCE(tx.total_spent, 0) AS total_spent,
    tx.last_purchase,
    DATEDIFF((SELECT MAX(transaction_date) FROM transactions),
             tx.last_purchase) AS days_since_last_purchase,
    COALESCE(tk.total_tickets, 0) AS total_tickets,
    CASE
        WHEN tx.last_purchase IS NULL
             OR DATEDIFF((SELECT MAX(transaction_date) FROM transactions),
                         tx.last_purchase) > 90
             OR COALESCE(tk.total_tickets, 0) >= 3 THEN 'High Risk'
        WHEN DATEDIFF((SELECT MAX(transaction_date) FROM transactions),
                      tx.last_purchase) > 45
             OR COALESCE(tk.total_tickets, 0) >= 2 THEN 'Medium Risk'
        ELSE 'Low Risk'
    END AS risk_tier
FROM customers c
LEFT JOIN (
    SELECT customer_id,
           SUM(amount) AS total_spent,
           MAX(transaction_date) AS last_purchase
    FROM transactions
    GROUP BY customer_id
) AS tx ON tx.customer_id = c.customer_id
LEFT JOIN (
    SELECT customer_id,
           COUNT(DISTINCT ticket_id) AS total_tickets
    FROM support_tickets
    GROUP BY customer_id
) AS tk ON tk.customer_id = c.customer_id;

-- Preview the model
SELECT * FROM customer_risk LIMIT 20;


-- ----------------------------------------------------------
-- Risk tier summary: how many customers per tier
-- ----------------------------------------------------------

SELECT risk_tier, COUNT(*) AS customer_count,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM customer_risk), 1) AS pct_of_customers
FROM customer_risk
GROUP BY risk_tier;


-- ----------------------------------------------------------
-- Ticket volume vs. risk tier.
-- Caution: 3+ tickets is itself a High Risk rule, so that
-- bucket is 100% High Risk by construction. For customers
-- with 0 to 2 tickets, High Risk comes only from inactivity.
-- ----------------------------------------------------------

SELECT
    CASE
        WHEN total_tickets = 0 THEN '0 tickets'
        WHEN total_tickets BETWEEN 1 AND 2 THEN '1-2 tickets'
        ELSE '3+ tickets'
    END AS ticket_bucket,
    COUNT(*) AS customers,
    ROUND(100.0 * SUM(CASE WHEN risk_tier = 'High Risk' THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_high_risk
FROM customer_risk
GROUP BY ticket_bucket;


-- ----------------------------------------------------------
-- What puts customers in the High Risk tier?
-- ----------------------------------------------------------

SELECT
    CASE
        WHEN last_purchase IS NULL THEN 'No purchases'
        WHEN days_since_last_purchase > 90 AND total_tickets >= 3 THEN 'Inactive 90+ days and 3+ tickets'
        WHEN days_since_last_purchase > 90 THEN 'Inactive 90+ days'
        ELSE '3+ tickets'
    END AS high_risk_reason,
    COUNT(*) AS customers
FROM customer_risk
WHERE risk_tier = 'High Risk'
GROUP BY high_risk_reason;
