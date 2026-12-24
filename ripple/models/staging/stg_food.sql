-- models/staging/stg_food.sql
-- One clean row per food item

with source as (

    select *
    from {{ source('raw', 'food') }}
    where f_id is not null
    -- keep one row per food item: the latest loaded
    qualify row_number() over (partition by f_id order by _idx desc) = 1

),

trimmed as (

    select
        f_id                                                         as food_id,

        -- remove extra spaces, turn blanks into nulls
        nullif(trim(regexp_replace(item::varchar, '[ ]+', ' ')), '') as food_name,

        -- keep letters only, in lower case: 'Non-Veg', 'NON VEG', 'non_veg' -> 'nonveg'
        lower(regexp_replace(veg_or_non_veg::varchar, '[^A-Za-z]', '')) as food_type_raw
    from source

)

select
    food_id,
    food_name,

    -- anything not recognised becomes null
    case
        when food_type_raw in ('nonveg', 'nonvegetarian') then 'Non-Veg'
        when food_type_raw in ('veg', 'vegetarian')       then 'Veg'
    end as food_type

from trimmed