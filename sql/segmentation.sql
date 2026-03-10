-- ============================================================
-- Customer Segmentation & Cohort Analysis - SQL
-- Table: online_retail (InvoiceNo, StockCode, Description, Quantity,
--        InvoiceDate, UnitPrice, CustomerID, Country)
-- Dataset: UCI Online Retail (UK e-commerce, 2010-2011)
-- ============================================================

-- 1. Cleaning view: drop cancellations, returns, and rows with no customer
--    (cancellations have an InvoiceNo starting with 'C')
CREATE OR REPLACE VIEW clean_sales AS
SELECT
    InvoiceNo,
    CustomerID,
    InvoiceDate,
    Quantity,
    UnitPrice,
    Quantity * UnitPrice AS revenue
FROM online_retail
WHERE CustomerID IS NOT NULL
  AND InvoiceNo NOT LIKE 'C%'
  AND Quantity  > 0
  AND UnitPrice > 0;

-- 2. RFM base table: one row per customer
--    Recency = days since last purchase (relative to the dataset's last date)
WITH snapshot AS (
    SELECT MAX(InvoiceDate) + INTERVAL 1 DAY AS snap_date FROM clean_sales
)
SELECT
    s.CustomerID,
    DATE_DIFF('day', MAX(s.InvoiceDate), (SELECT snap_date FROM snapshot)) AS recency_days,
    COUNT(DISTINCT s.InvoiceNo)                                            AS frequency,
    ROUND(SUM(s.revenue), 2)                                              AS monetary
FROM clean_sales s
GROUP BY s.CustomerID;

-- 3. RFM scoring with quartiles (NTILE), then a readable segment label
WITH rfm AS (
    SELECT
        CustomerID,
        DATE_DIFF('day', MAX(InvoiceDate),
                  (SELECT MAX(InvoiceDate) + INTERVAL 1 DAY FROM clean_sales)) AS recency,
        COUNT(DISTINCT InvoiceNo) AS frequency,
        SUM(revenue)              AS monetary
    FROM clean_sales
    GROUP BY CustomerID
),
scored AS (
    SELECT *,
        -- recency: lower is better, so reverse the score
        5 - NTILE(4) OVER (ORDER BY recency)            AS R,
        NTILE(4) OVER (ORDER BY frequency)              AS F,
        NTILE(4) OVER (ORDER BY monetary)               AS M
    FROM rfm
)
SELECT
    CustomerID, recency, frequency, ROUND(monetary,2) AS monetary, R, F, M,
    CASE
        WHEN R >= 3 AND F >= 3 AND M >= 3 THEN 'Champions'
        WHEN R >= 3 AND F >= 2            THEN 'Loyal'
        WHEN R >= 3                       THEN 'Recent/Promising'
        WHEN R =  2 AND F >= 2            THEN 'At Risk'
        WHEN R =  1 AND M >= 3            THEN 'Can''t Lose'
        ELSE 'Hibernating'
    END AS segment
FROM scored;

-- 4. Segment summary: the headline table (who they are, what they're worth)
WITH rfm AS (
    SELECT CustomerID,
        DATE_DIFF('day', MAX(InvoiceDate),
                  (SELECT MAX(InvoiceDate) + INTERVAL 1 DAY FROM clean_sales)) AS recency,
        COUNT(DISTINCT InvoiceNo) AS frequency, SUM(revenue) AS monetary
    FROM clean_sales GROUP BY CustomerID
),
scored AS (
    SELECT *, 5 - NTILE(4) OVER (ORDER BY recency) AS R,
        NTILE(4) OVER (ORDER BY frequency) AS F,
        NTILE(4) OVER (ORDER BY monetary)  AS M
    FROM rfm
),
labelled AS (
    SELECT *,
        CASE
            WHEN R>=3 AND F>=3 AND M>=3 THEN 'Champions'
            WHEN R>=3 AND F>=2          THEN 'Loyal'
            WHEN R>=3                   THEN 'Recent/Promising'
            WHEN R=2  AND F>=2          THEN 'At Risk'
            WHEN R=1  AND M>=3          THEN 'Can''t Lose'
            ELSE 'Hibernating'
        END AS segment
    FROM scored
)
SELECT
    segment,
    COUNT(*)                                                  AS customers,
    ROUND(100.0*COUNT(*)/SUM(COUNT(*)) OVER (), 1)            AS pct_customers,
    ROUND(SUM(monetary), 0)                                   AS total_revenue,
    ROUND(100.0*SUM(monetary)/SUM(SUM(monetary)) OVER (), 1) AS pct_revenue,
    ROUND(AVG(monetary), 0)                                   AS avg_customer_value
FROM labelled
GROUP BY segment
ORDER BY total_revenue DESC;

-- 5. Monthly cohort retention
--    Cohort = month of a customer's first purchase.
--    cohort_index = months between first purchase month and activity month.
WITH first_purchase AS (
    SELECT CustomerID, DATE_TRUNC('month', MIN(InvoiceDate)) AS cohort_month
    FROM clean_sales GROUP BY CustomerID
),
activity AS (
    SELECT DISTINCT s.CustomerID,
        DATE_TRUNC('month', s.InvoiceDate) AS active_month,
        f.cohort_month
    FROM clean_sales s
    JOIN first_purchase f USING (CustomerID)
)
SELECT
    cohort_month,
    DATE_DIFF('month', cohort_month, active_month) AS cohort_index,
    COUNT(DISTINCT CustomerID)                     AS active_customers
FROM activity
GROUP BY cohort_month, cohort_index
ORDER BY cohort_month, cohort_index;
