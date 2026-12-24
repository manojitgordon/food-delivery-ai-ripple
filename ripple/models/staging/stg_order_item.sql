-- models/staging/stg_order_items.sql
-- One clean row per order line (a food item within an order)

with source as (

    select *
    from {{ source('raw', 'order_items') }}
    where order_item_id is not null
    -- keep one row per order line
    qualify row_number() over (partition by order_item_id order by order_id) = 1

)

select
    order_item_id,
    order_id,
    r_id                                    as restaurant_id,
    f_id                                    as food_id,

    try_to_number(trim(quantity::varchar))  as quantity,

    -- remove the rupee symbol and commas: '₹ 1,200.50' -> 1200.50
    try_to_decimal(
        regexp_substr(replace(price::varchar, ',', ''), '-?[0-9]+([.][0-9]+)?'),
        12, 2
    )                                       as unit_price,

    try_to_decimal(
        regexp_substr(replace(line_amount::varchar, ',', ''), '-?[0-9]+([.][0-9]+)?'),
        12, 2
    )                                       as line_amount

from source