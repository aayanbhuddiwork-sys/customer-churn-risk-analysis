-- ============================================================
-- Customer Churn & Risk Segmentation Analysis
-- Run this after schema.sql and after loading the 3 CSVs
-- from /data into their matching tables.
-- ============================================================

USE churn_analysis;


-- ----------------------------------------------------------
-- Per-customer spend and purchase recency
-- (aggregation: SUM, MAX, GROUP BY)
-- ----------------------------------------------------------

SELECT customer_id,
       SUM(amount) AS total_spent,
       MAX(transaction_date) AS last_purchase,
       DATEDIFF(CURDATE(), MAX(transaction_date)) AS days_since_last_purchase
FROM transactions
GROUP BY customer_id;


-- ----------------------------------------------------------
-- Full risk model — joins ALL customers (including those with
-- zero transactions) with their spend, recency, AND support
-- ticket count.
-- (LEFT JOIN + aggregation + CASE)
-- ----------------------------------------------------------

SELECT
    c.customer_id,
    COALESCE(SUM(t.amount), 0) AS total_spent,
    DATEDIFF(CURDATE(), MAX(t.transaction_date)) AS days_since_last_purchase,
    COUNT(DISTINCT s.ticket_id) AS total_tickets,
    CASE
        WHEN DATEDIFF(CURDATE(), MAX(t.transaction_date)) > 90
             OR MAX(t.transaction_date) IS NULL
             OR COUNT(DISTINCT s.ticket_id) >= 3 THEN 'High Risk'
        WHEN DATEDIFF(CURDATE(), MAX(t.transaction_date)) > 45
             OR COUNT(DISTINCT s.ticket_id) >= 2 THEN 'Medium Risk'
        ELSE 'Low Risk'
    END AS risk_tier
FROM customers c
LEFT JOIN transactions t ON t.customer_id = c.customer_id
LEFT JOIN support_tickets s ON s.customer_id = c.customer_id
GROUP BY c.customer_id;


-- ----------------------------------------------------------
-- Risk tier summary — how many customers per tier
-- (SUBQUERY: risk_tier is computed in an inner query, then
-- grouped/counted in the outer query, since MySQL won't let
-- you GROUP BY a column built from an aggregate function)
-- ----------------------------------------------------------

SELECT risk_tier, COUNT(*) AS customer_count
FROM (
    SELECT c.customer_id,
        COALESCE(SUM(t.amount), 0) AS total_spent,
        DATEDIFF(CURDATE(), MAX(t.transaction_date)) AS days_since_last_purchase,
        COUNT(DISTINCT s.ticket_id) AS total_tickets,
        CASE
            WHEN DATEDIFF(CURDATE(), MAX(t.transaction_date)) > 90
                 OR MAX(t.transaction_date) IS NULL
                 OR COUNT(DISTINCT s.ticket_id) >= 3 THEN 'High Risk'
            WHEN DATEDIFF(CURDATE(), MAX(t.transaction_date)) > 45
                 OR COUNT(DISTINCT s.ticket_id) >= 2 THEN 'Medium Risk'
            ELSE 'Low Risk'
        END AS risk_tier
    FROM customers c
    LEFT JOIN transactions t ON t.customer_id = c.customer_id
    LEFT JOIN support_tickets s ON s.customer_id = c.customer_id
    GROUP BY c.customer_id
) AS customer_risk
GROUP BY risk_tier;

-- Result: Low Risk 4,194 | Medium Risk 2,112 | High Risk 4,194


-- ----------------------------------------------------------
-- Churn driver analysis — does support ticket volume predict
-- risk? (same subquery pattern, bucketed by ticket count)
-- ----------------------------------------------------------

SELECT
    CASE
        WHEN total_tickets = 0 THEN '0 tickets'
        WHEN total_tickets BETWEEN 1 AND 2 THEN '1-2 tickets'
        ELSE '3+ tickets'
    END AS ticket_bucket,
    COUNT(*) AS customers,
    ROUND(100.0 * SUM(CASE WHEN risk_tier = 'High Risk' THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_high_risk
FROM (
    SELECT c.customer_id,
        COALESCE(SUM(t.amount), 0) AS total_spent,
        DATEDIFF(CURDATE(), MAX(t.transaction_date)) AS days_since_last_purchase,
        COUNT(DISTINCT s.ticket_id) AS total_tickets,
        CASE
            WHEN DATEDIFF(CURDATE(), MAX(t.transaction_date)) > 90
                 OR MAX(t.transaction_date) IS NULL
                 OR COUNT(DISTINCT s.ticket_id) >= 3 THEN 'High Risk'
            WHEN DATEDIFF(CURDATE(), MAX(t.transaction_date)) > 45
                 OR COUNT(DISTINCT s.ticket_id) >= 2 THEN 'Medium Risk'
            ELSE 'Low Risk'
        END AS risk_tier
    FROM customers c
    LEFT JOIN transactions t ON t.customer_id = c.customer_id
    LEFT JOIN support_tickets s ON s.customer_id = c.customer_id
    GROUP BY c.customer_id
) AS customer_risk
GROUP BY ticket_bucket;

-- Result: 0 tickets -> 0.0% High Risk | 1-2 tickets -> 16.4% High Risk | 3+ tickets -> 100.0% High Risk
-- KEY FINDING: Even 1-2 tickets pushes 16.4% of otherwise-active customers into High Risk --
-- a useful early-warning signal for the retention/marketing team.
