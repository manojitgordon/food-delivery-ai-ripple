-- models/marts/fct_orders.sql
-- One row per order: all stg_orders columns, loaded incrementally

{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='order_id',
        on_schema_change='append_new_columns'
    )
}}

select
    -- keys
    order_id,
    user_id,            -- joins to dim_customer
    restaurant_id,      -- joins to dim_restaurants
    order_date,         -- joins to dim_date.date_day
    ordered_at,

    -- order details
    restaurant_city,
    cuisine,
    payment_method,
    order_status,

    -- quantities and amounts
    items_count,
    sales_qty,
    subtotal,
    discount,
    delivery_fee,
    gst,
    sales_amount,
    currency,

    -- service
    order_rating,
    delivery_time_min

from {{ ref('stg_orders') }}

{% if is_incremental() %}
-- after the first run: only new orders, plus the last 3 days again
-- so recent changes (such as Pending -> Delivered) are picked up
where order_date >= (
    select dateadd(day, -3, coalesce(max(order_date), '1900-01-04'::date))
    from {{ this }}
)
{% endif %}