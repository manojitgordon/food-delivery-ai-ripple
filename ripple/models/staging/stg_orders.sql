-- models/staging/stg_orders.sql
-- One clean row per order

{% set amount_columns = ['subtotal', 'discount', 'delivery_fee', 'gst', 'sales_amount'] %}

with source as (

    select *
    from {{ source('raw', 'orders') }}
    where order_id is not null
    -- keep one row per order: the latest timestamp
    qualify row_number() over (partition by order_id order by order_timestamp desc nulls last) = 1

),

cleaned as (

    select
        order_id,
        user_id,
        r_id                                                as restaurant_id,

        try_to_timestamp_ntz(order_timestamp::varchar)      as ordered_at,
        try_to_date(order_date::varchar)                    as order_date_raw,

        -- 'Koramangala, Bangalore' -> 'Bangalore'
        nullif(initcap(trim(split_part(restaurant_city::varchar, ',', -1))), '') as restaurant_city,
        nullif(trim(cuisine::varchar), '')                  as cuisine,

        try_to_number(trim(items_count::varchar))           as items_count,
        try_to_number(trim(sales_qty::varchar))             as sales_qty,

        -- remove the rupee symbol and commas: '₹ 1,200.50' -> 1200.50
        {% for col in amount_columns %}
        try_to_decimal(
            regexp_substr(replace({{ col }}::varchar, ',', ''), '-?[0-9]+([.][0-9]+)?'),
            12, 2
        )                                                   as {{ col }},
        {% endfor %}

        nullif(upper(trim(currency::varchar)), '')          as currency,

        -- 'credit_card' -> 'CREDIT CARD', 'upi' -> 'UPI'
        nullif(upper(trim(regexp_replace(payment_method::varchar, '[_ ]+', ' '))), '')  as payment_method,

        -- 'DELIVERED' -> 'Delivered'
        nullif(initcap(trim(regexp_replace(order_status::varchar, '[_ ]+', ' '))), '')  as order_status,

        try_to_decimal(trim(customer_rating::varchar), 5, 2) as rating_num,

        -- '45 mins' -> 45
        try_to_decimal(
            regexp_substr(delivery_time_min::varchar, '[0-9]+([.][0-9]+)?'),
            8, 2
        )                                                   as delivery_time_min
    from source

)

select
    order_id,
    user_id,
    restaurant_id,

    ordered_at,
    -- use the timestamp if the date is missing
    coalesce(order_date_raw, ordered_at::date)              as order_date,

    restaurant_city,
    cuisine,
    items_count,
    sales_qty,

    subtotal,
    discount,
    delivery_fee,
    gst,
    sales_amount,
    currency,

    payment_method,
    order_status,

    -- '--' and anything outside 0 to 5 become null
    case when rating_num between 0 and 5 then rating_num end as order_rating,
    delivery_time_min

from cleaned