-- models/staging/stg_menu.sql
-- One clean row per menu entry (a food item sold by a restaurant)

with source as (

    select *
    from {{ source('raw', 'menu') }}
    where menu_id is not null
    -- keep one row per menu entry: the latest loaded
    qualify row_number() over (partition by menu_id order by _idx desc) = 1

)

select
    menu_id,
    r_id                                as restaurant_id,
    f_id                                as food_id,

    -- trim spaces, turn blanks into nulls
    nullif(trim(cuisine::varchar), '')  as cuisine,

    -- remove the rupee symbol and commas: '₹ 1,200.50' -> 1200.50
    try_to_decimal(
        regexp_substr(replace(price::varchar, ',', ''), '[0-9]+([.][0-9]+)?'),
        12, 2
    )                                   as price_inr

from source