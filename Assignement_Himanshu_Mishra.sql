-- A. Core SQL (Joins, Aggregation)	

-- 1.Revenue by day (paid orders only). 
-- Columns: order_date, orders, revenue_usd, discounts_usd, shipping_usd, tax_usd.
select date(order_ts) as order_date,
count(order_id) as orders,
SUM(subtotal_usd - discount_usd + shipping_usd + tax_usd) AS revenue_usd,
sum(discount_usd) as discounts_usd,
sum(shipping_usd) as shipping_usd,
sum(tax_usd) as tax_usd 
from orders
where order_status = 'paid'
group by date(order_ts);

-- This query filters for paid orders only, then groups them by the order date. 
-- It counts the number of orders and aggregates key financial metrics. 
-- Revenue is computed as subtotal - discount + shipping + tax, 
-- while discounts, shipping, and tax are also reported separately. 
-- This provides a clear daily breakdown of sales performance


-- 2.Top categories by revenue in July 2025 (exclude refunded/cancelled).
select p.category,sum(oi.unit_price_usd*oi.quantity) as total_revenue_usd from order_items as oi
join orders as o on oi.order_id = o.order_id
join products as p on oi.product_id = p.product_id
where extract(month from o.order_ts) = 7 and o.order_status != 'refunded'
group by p.category
order by total_revenue_usd desc;

-- This query joins order_items, orders, and products to calculate category-level revenue in July 2025. 
-- Revenue is computed as unit_price × quantity. 
-- The filter ensures only paid orders in July are included, excluding refunded/cancelled ones. 
-- Finally, results are grouped by category and sorted by total revenue in descending order.


-- 3.New vs. repeat orders by day in July 2025 
-- (define “new” as first-ever order for customer on/before that day).

select o.order_ts,
sum(case when date(o.order_ts) = date(c.first_order_at) then 1 else 0 end) as new_order,
sum(case when date(o.order_ts) != date(c.first_order_at) then 1 else 0 end) as repeat_order
from orders as o 
join customers as c on o.customer_id = c.customer_id
where extract(month from o.order_ts) = 7 and o.order_status = 'paid'
group by o.order_ts;

-- In the above problem we only consider the transactions which is paid, 
-- we exclude the refunded order_status


-- 4.Average order value (AOV) by traffic source (from web_sessions.source_medium)
-- for sessions that resulted in purchase (join via purchase events → orders).

select ws.source_medium,
round(avg(o.subtotal_usd - o.discount_usd + o.shipping_usd + o.tax_usd),2) as avg_order_value_usd
from web_sessions as ws
join web_events as we on ws.session_id = we.session_id
join orders as o on we.event_ts = o.order_ts and ws.customer_id = o.customer_id
where we.event_name = 'purchase' and o.order_status = 'paid'
group by ws.source_medium;

-- B. Web Analytics & Funnel

-- 5.Build a funnel 
-- (pageview → view_product → add_to_cart → begin_checkout → purchase) 
-- for July 2025 from web_events. Report counts and step-to-step conversion rates

with funnel as(select ws.session_id,
max(case when we.event_name = 'pageview' then 1 else 0 end) as did_pageview,
max(case when we.event_name = 'view_product' then 1 else 0 end) as did_view_product,
max(case when we.event_name = 'add_to_cart' then 1 else 0 end) as did_add_to_cart,
max(case when we.event_name = 'begin_checkout' then 1 else 0 end) as did_begin_checkout,
max(case when we.event_name = 'purchase' then 1 else 0 end) as did_purchase
from web_events as we
join web_sessions as ws on we.session_id = ws.session_id
where extract(month from we.event_ts) = 7
group by ws.session_id)
select 
sum(did_pageview) as pageview_session,
sum(did_view_product) as view_product_session,
round(100.0 * sum(did_view_product)/nullif(sum(did_pageview),0),2) as pageview_to_view_rate,
sum(did_add_to_cart) as did_add_to_cart_session,
round(100.0 * sum(did_add_to_cart)/nullif(sum(did_view_product),0),2) as viewproduct_to_addcart_rate,
sum(did_begin_checkout) as did_begin_checkout_session,
round(100.0 * sum(did_begin_checkout)/nullif(sum(did_add_to_cart),0),2) as addcart_to_checkout_rate,
sum(did_purchase) as did_purchase_session,
round(100.0 * sum(did_purchase)/nullif(sum(did_begin_checkout),0),2) as checkout_to_purchase_rate
from funnel;

-- 6.Session-to-order attribution: attribute each paid order to the most recent 
-- session within 7 days before the order_ts for the same customer (if any). 
-- Output: order_id, customer_id, order_ts, source_medium_attributed.

with paid_orders as (select order_id,customer_id,order_ts
from orders
where order_status = 'paid'),
cte as(select po.order_id,po.customer_id,po.order_ts,ws.source_medium,ws.session_start
from paid_orders as po
left join web_sessions as ws on po.customer_id = ws.customer_id
and ws.session_start <= po.order_ts
and ws.session_start between po.order_ts - interval '7 day' and po.order_ts),
recent as (select *,row_number() over (partition by c.order_id order by session_start desc) as rn
from cte as c)
select order_id, customer_id, order_ts, source_medium as source_medium_attributed
from recent
where rn = 1;

-- 7.Device split: purchase conversion rate by device 
-- (sessions that contain a purchase / total sessions) for July 2025.

with cte as(select ws.session_id, ws.device,
sum(case when we.event_name = 'purchase' then 1 else 0 end) as did_purchase
from web_sessions as ws 
join web_events as we on ws.session_id = we.session_id
where extract(month from we.event_ts) = 7
group by ws.session_id,ws.device)
select device,
count(*) as total_session,
sum(did_purchase) as session_with_purchase,
round(100.0 * sum(did_purchase)/count(*),2) as conversion_rate
from cte
group by device;

-- C. KPIs & Cohorts

-- 8.	Week 27 of 2025 (2025-07-01 to 2025-07-07): 
-- compute CAC and Blended ROAS by channel using marketing_spend and attributed revenue (from Q6). 
-- Define:
-- ○	CAC = spend / # of new customers acquired that week (paid orders only).
-- ○	Blended ROAS = revenue / spend (all paid revenue that week).

with paid_orders as(select order_id, customer_id, order_ts, 
(subtotal_usd - discount_usd + shipping_usd + tax_usd) as net_revenue from orders
where order_status = 'paid'
and order_ts between '2025-07-01' and '2025-07-07'),
attribute_cte as(select po.*,ws.session_start,ws.source_medium,
CASE
      WHEN ws.source_medium LIKE 'google / cpc%' THEN 'google_cpc'
      WHEN ws.source_medium LIKE 'meta / cpc%'   THEN 'meta_ads'
      WHEN ws.source_medium LIKE 'email / %'     THEN 'email'
      ELSE NULL
      END AS channel
from paid_orders as po
left join web_sessions as ws on po.customer_id = ws.customer_id
and ws.session_start <= po.order_ts
and ws.session_start between po.order_ts - interval '7 day' and po.order_ts),
recent_cte as(select *, row_number() over (partition by order_id order by session_start desc) as rn 
from attribute_cte),
most_recent as (select order_id, customer_id, order_ts, net_revenue, session_start, source_medium, channel
from recent_cte where rn = 1),
spend_cte as (select channel,sum(cost_usd) as spend
from marketing_spend
where spend_date between '2025-07-01' and '2025-07-07'
group by channel),
new_customer_cte as (select customer_id from customers
where date(first_order_at) between '2025-07-01' and '2025-07-07')
select a.channel, 
sum(s.spend) as total_spend, 
count(distinct case when a.customer_id in (select customer_id from new_customer_cte) then a.customer_id end)
as new_customers,
sum(a.net_revenue) as total_revenue,
round(sum(s.spend)/nullif(count(distinct case when a.customer_id in (select customer_id from new_customer_cte) then a.customer_id end),0),2) 
as "CAC",
round(sum(a.net_revenue)/nullif(sum(s.spend),0),2) as "Blended_ROAS"
from most_recent as a
join spend_cte as s on a.channel = s.channel
group by a.channel;

-- 9.Monthly cohort retention: For customers whose first_order_at is in July 2025, 
-- compute the % who placed any order in August 2025.

with july_first_order as (select customer_id from customers
where extract(month from first_order_at) = 7),
aug_orders as (select distinct customer_id from orders
where extract(month from order_ts) = 8)
select count(distinct jfo.customer_id) as july_new_customers,
count(distinct ao.customer_id) as retained_in_aug,
round(100.0 * count(distinct ao.customer_id)/nullif(count(distinct jfo.customer_id),0),2) 
as retention_rate
from july_first_order as jfo
left join aug_orders as ao on jfo.customer_id = ao.customer_id;

-- 10.Category mix for first orders only: 
-- share of each product category appearing in a customer’s first paid order.

with categories as (select p.category, count(*) as category_count
from orders as o
join customers as c on o.customer_id = c.customer_id and date(o.order_ts) = date(c.first_order_at)
join order_items as oi on o.order_id = oi.order_id
join products as p on oi.product_id = p.product_id
group by p.category)
select category,round((category_count)/(select sum(category_count) from categories),2) as categories_share_on_firstorder
from categories;

-- D. Advanced (Window Functions)

-- 11.Compute 90-day LTV (gross item revenue, exclude refunds) 
-- for customers whose first_order_at is in July 2025.

with july_customers as (
select customer_id, first_order_at
from customers
where extract(month from first_order_at) = 7),
customer_order_90days as (select o.customer_id, o.order_id, o.order_ts
from orders as o
join july_customers as jc on o.customer_id = jc.customer_id
where o.order_status = 'paid'
and o.order_ts between jc.first_order_at and jc.first_order_at + interval '90 day')
select co.customer_id, sum(oi.quantity*oi.unit_price_usd) as "LTV"
from customer_order_90days as co
join order_items as oi on co.order_id = oi.order_id
group by co.customer_id;

-- 12.RFM Bucketing as of 2025-08-15:
-- ●	Recency = days since last paid order,
-- ●	Frequency = count of paid orders,
-- ●	Monetary = total paid revenue.
-- Assign each metric into terciles (1=low, 3=high) and output customer_id, R, F, M, RFM_Score.

with paid_orders as(select customer_id,
order_ts,
(subtotal_usd - discount_usd + shipping_usd + tax_usd) AS total_paid
from orders
where order_status = 'paid'),
rfm_attributes as (select customer_id,
('2025-08-15'::date - max(order_ts)::date) as recency,
count(*) as frequency,
sum(total_paid) as monetary
from paid_orders
group by customer_id),
rfm as(select customer_id,recency,
ntile(3) over (order by recency desc) as R,
frequency,
ntile(3) over (order by frequency asc) as F,
monetary,
ntile(3) over (order by monetary asc) as M
from rfm_attributes)
select r,f,m,concat(r,f,m) as rfm_score
from rfm;


