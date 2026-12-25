-- models/marts/fct_order_items.sql
-- One row per order line: all stg_order_items columns plus order_date, loaded incrementally

{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='order_item_id',
        on_schema_change='append_new_columns'
    )
}}

select
    -- keys
    i.order_item_id,
    i.order_id,           -- joins to fct_orders
    i.restaurant_id,      -- joins to dim_restaurants
    i.food_id,            -- joins to dim_food
    o.order_date,         -- joins to dim_date.date_day (comes from stg_orders)

    -- quantities and amounts
    i.quantity,
    i.unit_price,
    i.line_amount

from {{ ref('stg_order_item') }} i
left join {{ ref('stg_orders') }} o
    on i.order_id = o.order_id

{% if is_incremental() %}
-- after the first run: only lines from new orders, plus the last 3 days again
where o.order_date >= (
    select dateadd(day, -3, coalesce(max(order_date), '1900-01-04'::date))
    from {{ this }}
)
{% endif %}