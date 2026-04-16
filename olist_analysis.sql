use olist_analytics;

-- RFM segmentation 

CREATE VIEW rfm_model AS 
WITH rd AS (
    SELECT MAX(order_purchase_timestamp) AS max_date
    FROM orders
),
base AS (
    SELECT 
        customer_unique_id,
        SUM(payment_value) AS monetary,
        COUNT(DISTINCT o.order_id) AS frequency,
        MAX(order_purchase_timestamp) AS last_order_date
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    JOIN order_payments op ON o.order_id = op.order_id
    GROUP BY customer_unique_id
),
final AS (
    SELECT
        customer_unique_id,
        monetary,
        frequency,
        DATEDIFF(max_date, last_order_date) AS recency
    FROM base CROSS JOIN rd
),
scored AS (
    SELECT 
        customer_unique_id,
        monetary,
        frequency,
        recency,
        NTILE(5) OVER (ORDER BY recency DESC) AS r_score,
        NTILE(5) OVER (ORDER BY monetary ASC) AS m_score
    FROM final
)
SELECT *,
    CASE 
        WHEN r_score >= 4 AND m_score >= 4 THEN 'Loyalists'
        WHEN r_score >= 4 AND m_score < 4 THEN 'Newcomers'
        WHEN r_score < 4 AND m_score >= 4 THEN 'Sleeping Giants'
        WHEN r_score < 4 AND m_score < 4 THEN 'Churned'
    END AS segment
FROM scored;


SELECT * FROM rfm_model LIMIT 10;

SELECT 
segment,
count(*) as segment_count
FROM rfm_model
GROUP BY segment;


-- COHORT ANALYSIS 


CREATE VIEW cohort_retention_model as 
WITH cohort_base AS(
SELECT 
customer_unique_id,
DATE_FORMAT(MIN(order_purchase_timestamp),'%Y-%m') AS cohort_month
FROM customers c
JOIN orders o ON o.customer_id=c.customer_id
GROUP BY customer_unique_id
),
mn AS (
    SELECT
        cb.customer_unique_id,
        cohort_month,
        DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,
        TIMESTAMPDIFF(MONTH,
            STR_TO_DATE(CONCAT(cohort_month, '-01'), '%Y-%m-%d'),
            order_purchase_timestamp
        ) AS month_number
    FROM cohort_base cb
    JOIN customers c ON c.customer_unique_id = cb.customer_unique_id
    JOIN orders o ON o.customer_id = c.customer_id
),
cohort_retention AS (
    SELECT 
        cohort_month,
        month_number,
        COUNT(DISTINCT customer_unique_id) AS retained_customers
    FROM mn 
    GROUP BY cohort_month, month_number
),
cohort_size as (
SELECT *,
FIRST_VALUE(retained_customers) 
OVER (PARTITION BY cohort_month ORDER BY month_number) AS cohort_size
FROM cohort_retention
)
select *,
round(retained_customers/cohort_size*100,2) as  retention_rate
from cohort_size;

-- FUNNEL ANALYSIS

CREATE VIEW Funnel_analysis_model AS
with f as (
 select 
order_status,
 count(*) as order_count 
from orders 
group by order_status 
)
 select * ,
 round(order_count/(select count(*) from orders) *100,2) as pct_of_total,
case
when order_status='created' then 1 
when order_status='approved' then 2
when order_status='invoiced' then 3
when order_status='processing' then 4
when order_status='shipped' then 5
when order_status='delivered' then 6
when order_status='canceled' then 7
when order_status='unavailable' then 8
end as stage_order
 from f
order by stage_order; 

-- SELLER RANKING

CREATE VIEW seller_rank_model AS
with seller_base as (
select seller_id,
sum(price) as gmv,
count(distinct oi.order_id) as volume,
avg(review_score) as stars
from order_items oi
join order_reviews orv on orv.order_id=oi.order_id
group by seller_id
),
seller_ranked as (
select *,
rank() over(order by gmv desc) as gmv_rank,
rank() over (order by volume desc) as vol_rank,
rank() over (order by stars desc) as stars_rank
from seller_base
) 
select * ,
(gmv_rank+vol_rank+stars_rank)/3 as composite_score
from seller_ranked
order by composite_score;

SELECT * FROM seller_rank_model;

-- REPEAT PURCHASE 

CREATE VIEW repeat_purchase_model as
with repeatt as (
select 
customer_unique_id,
count(order_id) as order_count
from customers c 
join orders o on o.customer_id=c.customer_id
group by customer_unique_id
having count(order_id)>1
)
select 
count(*) as repeat_customer,
(select count(distinct customer_unique_id) from customers) as total_customers,
round(count(*)/(select count(distinct customer_unique_id) from customers)*100,2) as repeat_percentage
from repeatt;