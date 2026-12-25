-- models/marts/mart_daily_city_revenue.sql
-- One row per city per day

{{ config(materialized='table') }}

with orders as (

    select
        *,
        coalesce(restaurant_city, 'Unknown') as city,

        -- orders with these statuses are counted but earn no revenue
        coalesce(
            lower(order_status) like any ('cancel%', 'refund%', 'fail%', 'reject%'),
            false
        ) as is_lost
    from {{ ref('fct_orders') }}
    where order_date is not null

)

select
    order_date,
    city,

    -- orders
    count(*)                                                    as total_orders,
    count(case when is_lost then 1 end)                         as lost_orders,
    count(case when not is_lost then 1 end)                     as revenue_orders,
    round(100.0 * count(case when is_lost then 1 end) / count(*), 2) as lost_order_pct,

    -- customers who placed a revenue order that day
    count(distinct case when not is_lost then user_id end)      as customers,

    -- money, revenue orders only
    coalesce(sum(case when not is_lost then subtotal end), 0)     as subtotal,
    coalesce(sum(case when not is_lost then discount end), 0)     as discount,
    coalesce(sum(case when not is_lost then delivery_fee end), 0) as delivery_fee,
    coalesce(sum(case when not is_lost then gst end), 0)          as gst,
    coalesce(sum(case when not is_lost then sales_amount end), 0) as revenue,

    -- null when the city had no revenue orders that day
    round(avg(case when not is_lost then sales_amount end), 2)  as avg_order_value

from orders
group by order_date, city