USE olist;
select * from orders;
SELECT COUNT(*) FROM order_items;
-- Q1. Monthly revenue with month-over-month growth (CTE + LAG)
WITH monthly AS (
    SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS month,
           COUNT(DISTINCT o.order_id) AS orders,
           SUM(oi.price) AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT month, orders, revenue,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY month))
             / LAG(revenue) OVER (ORDER BY month), 1) AS mom_growth_pct
FROM monthly
ORDER BY month;
-- Q2. Top 10 categories by revenue and freight share
SELECT COALESCE(t.product_category_name_english, 'unknown') AS category,
       ROUND(SUM(oi.price), 0) AS revenue,
       ROUND(100 * SUM(oi.freight_value) / SUM(oi.price), 1) AS freight_pct,
       RANK() OVER (ORDER BY SUM(oi.price) DESC) AS revenue_rank
FROM order_items oi
JOIN products p ON p.product_id = oi.product_id
LEFT JOIN category_translation t
       ON t.product_category_name = p.product_category_name
GROUP BY 1
ORDER BY revenue DESC
LIMIT 10;
-- Q3. Late delivery rate and review score by state
SELECT c.customer_state,
       COUNT(*) AS orders,
       ROUND(100 * AVG(TIMESTAMPDIFF(DAY, o.order_estimated_delivery_date,
                                      o.order_delivered_customer_date) > 0), 1) AS late_pct,
       ROUND(AVG(r.review_score), 2) AS avg_score
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
LEFT JOIN (SELECT order_id, AVG(review_score) AS review_score
           FROM reviews GROUP BY order_id) r ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
HAVING COUNT(*) >= 200
ORDER BY late_pct DESC;
-- Q4. Repeat purchase rate
WITH per_customer AS (
    SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS n_orders
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT ROUND(100 * SUM(n_orders > 1) / COUNT(*), 2) AS repeat_customer_pct
FROM per_customer;
-- Q5. RFM segmentation (NTILE)
WITH base AS (
    SELECT c.customer_unique_id,
           DATEDIFF((SELECT MAX(order_purchase_timestamp) FROM orders),
                    MAX(o.order_purchase_timestamp)) AS recency_days,
           COUNT(DISTINCT o.order_id) AS frequency,
           SUM(oi.price) AS monetary
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
),
scored AS (
    SELECT *,
           NTILE(4) OVER (ORDER BY recency_days DESC) AS r,
           NTILE(4) OVER (ORDER BY monetary) AS m
    FROM base
)
SELECT CASE WHEN r = 4 AND m = 4 THEN 'Champions'
            WHEN r >= 3 AND m >= 3 THEN 'Loyal / high value'
            WHEN r = 1 THEN 'At risk / lapsed'
            ELSE 'Regular' END AS segment,
       COUNT(*) AS customers, ROUND(SUM(monetary), 0) AS revenue
FROM scored
GROUP BY 1
ORDER BY revenue DESC;

-- Q6. Sellers with the worst on-time performance (min 50 orders)
SELECT oi.seller_id,
       COUNT(DISTINCT o.order_id) AS orders,
       ROUND(100 * AVG(TIMESTAMPDIFF(DAY, o.order_estimated_delivery_date,
                                      o.order_delivered_customer_date) > 0), 1) AS late_pct
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY oi.seller_id
HAVING COUNT(DISTINCT o.order_id) >= 50
ORDER BY late_pct DESC
LIMIT 10;
SELECT
  ROUND(100 * AVG(order_delivered_customer_date > order_estimated_delivery_date), 2) AS late_exact,
  ROUND(100 * AVG(TIMESTAMPDIFF(DAY, order_estimated_delivery_date,
                                order_delivered_customer_date) > 0), 2) AS late_full_day
FROM orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL;
