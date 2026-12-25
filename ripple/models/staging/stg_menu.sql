-- models/staging/stg_menu.sql
-- One clean row per food item on a restaurant's menu
-- menu_id repeats: one menu holds many food items

with source as (

    select *
    from {{ source('raw', 'menu') }}
    where menu_id is not null
    -- remove only true repeats: same menu, restaurant and food item (keep the latest loaded)
    qualify row_number() over (partition by menu_id, r_id, f_id order by _idx desc) = 1

)

select
    -- unique key for the row
    menu_id::varchar
        || '-' || coalesce(r_id::varchar, 'none')
        || '-' || coalesce(f_id::varchar, 'none')   as menu_item_key,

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