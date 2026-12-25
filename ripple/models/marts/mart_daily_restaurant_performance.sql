-- models/marts/mart_daily_restaurant_performance.sql
-- One row per restaurant per day (only days with at least one order)

{{ config(materialized='table') }}

with orders as (

    select
        *,
        -- same rule as mart_daily_city_revenue
        coalesce(
            lower(order_status) like any ('cancel%', 'refund%', 'fail%', 'reject%'),
            false
        ) as is_lost
    from {{ ref('fct_orders') }}
    where order_date is not null

),

daily as (

    select
        order_date,
        restaurant_id,

        -- orders
        count(*)                                                    as total_orders,
        count(case when is_lost then 1 end)                         as lost_orders,
        count(case when not is_lost then 1 end)                     as revenue_orders,
        round(100.0 * count(case when is_lost then 1 end) / count(*), 2) as lost_order_pct,
        count(distinct case when not is_lost then user_id end)      as customers,

        -- money, revenue orders only
        coalesce(sum(case when not is_lost then discount end), 0)     as discount,
        coalesce(sum(case when not is_lost then sales_amount end), 0) as revenue,
        round(avg(case when not is_lost then sales_amount end), 2)  as avg_order_value,

        -- service, revenue orders only
        count(case when not is_lost then order_rating end)          as rated_orders,
        round(avg(case when not is_lost then order_rating end), 2)  as avg_order_rating,
        round(avg(case when not is_lost then delivery_time_min end), 1) as avg_delivery_time_min
    from orders
    group by order_date, restaurant_id

)

select
    d.order_date,
    d.restaurant_id,
    coalesce(r.restaurant_name, 'Unknown')  as restaurant_name,
    coalesce(r.city, 'Unknown')             as city,
    coalesce(r.primary_cuisine, 'Unknown')  as primary_cuisine,

    d.total_orders,
    d.lost_orders,
    d.revenue_orders,
    d.lost_order_pct,
    d.customers,

    d.discount,
    d.revenue,
    d.avg_order_value,

    d.rated_orders,
    d.avg_order_rating,
    d.avg_delivery_time_min,

    -- 1 = highest revenue in that city on that day
    rank() over (
        partition by d.order_date, coalesce(r.city, 'Unknown')
        order by d.revenue desc
    )                                       as revenue_rank_in_city

from daily d
left join {{ ref('dim_restaurant') }} r
    on d.restaurant_id = r.restaurant_id