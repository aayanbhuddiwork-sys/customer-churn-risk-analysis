-- ============================================================
-- Customer Churn & Risk Segmentation Analysis
-- Schema: database and table creation
-- ============================================================

CREATE DATABASE IF NOT EXISTS churn_analysis;
USE churn_analysis;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    signup_date DATE,
    region VARCHAR(20),
    product_category VARCHAR(30),
    contract_type VARCHAR(20)
);

CREATE TABLE transactions (
    transaction_id INT PRIMARY KEY,
    customer_id INT,
    transaction_date DATE,
    amount DECIMAL(10,2),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE support_tickets (
    ticket_id INT PRIMARY KEY,
    customer_id INT,
    ticket_date DATE,
    resolved TINYINT,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);
