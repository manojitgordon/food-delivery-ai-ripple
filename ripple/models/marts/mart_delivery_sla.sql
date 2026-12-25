-- models/marts/mart_delivery_sla.sql
-- Delivery time against target: one row per city per day

{{ config(materialized='table') }}

-- an order is on time if it is delivered in this many minutes or less
{% set sla_minutes = 45 %}

with orders as (

    select
        order_date,
        coalesce(restaurant_city, 'Unknown') as city,
        delivery_time_min
    from {{ ref('fct_orders') }}
    where order_date is not null
      -- same rule as the other marts: leave out cancelled, refunded, failed, rejected
      and not coalesce(
            lower(order_status) like any ('cancel%', 'refund%', 'fail%', 'reject%'),
            false
      )

)

select
    order_date,
    city,
    {{ sla_minutes }}                                           as sla_minutes,

    -- orders
    count(*)                                                    as orders,
    count(delivery_time_min)                                    as timed_orders,
    count(*) - count(delivery_time_min)                         as orders_without_time,

    -- on time or late, timed orders only
    count(case when delivery_time_min <= {{ sla_minutes }} then 1 end) as on_time_orders,
    count(case when delivery_time_min > {{ sla_minutes }} then 1 end)  as late_orders,
    round(
        100.0 * count(case when delivery_time_min <= {{ sla_minutes }} then 1 end)
        / nullif(count(delivery_time_min), 0),
        2
    )                                                           as on_time_pct,

    -- delivery time in minutes
    round(avg(delivery_time_min), 1)                            as avg_delivery_time_min,
    round(median(delivery_time_min), 1)                         as median_delivery_time_min,
    round(percentile_cont(0.9) within group (order by delivery_time_min), 1) as p90_delivery_time_min,
    max(delivery_time_min)                                      as max_delivery_time_min,

    -- how late the late orders were, on average
    round(avg(case when delivery_time_min > {{ sla_minutes }}
                   then delivery_time_min - {{ sla_minutes }} end), 1) as avg_minutes_late,

    -- spread of delivery times
    count(case when delivery_time_min <= 30 then 1 end)         as orders_up_to_30_min,
    count(case when delivery_time_min > 30 and delivery_time_min <= 45 then 1 end) as orders_31_to_45_min,
    count(case when delivery_time_min > 45 and delivery_time_min <= 60 then 1 end) as orders_46_to_60_min,
    count(case when delivery_time_min > 60 then 1 end)          as orders_over_60_min

from orders
group by order_date, city