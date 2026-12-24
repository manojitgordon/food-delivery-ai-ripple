-- models/staging/stg_restaurants.sql
-- One clean row per restaurant

with source as (

    select *
    from {{ source('raw', 'restaurants') }}
    where id is not null
    -- keep one row per restaurant: the latest loaded
    qualify row_number() over (partition by id order by _idx desc) = 1

),

-- trim everything and turn blanks into nulls
trimmed as (

    select
        id                                                      as restaurant_id,
        nullif(trim(regexp_replace(name::varchar, '[ ]+', ' ')), '') as restaurant_name,
        nullif(trim(city::varchar), '')                         as city_raw,
        nullif(trim(rating::varchar), '')                       as rating_raw,
        upper(replace(rating_count::varchar, ',', ''))          as rating_count_raw,
        cost::varchar                                           as cost_raw,
        nullif(trim(cuisine::varchar), '')                      as cuisine,
        nullif(trim(lic_no::varchar), '')                       as licence_raw,
        nullif(trim(link::varchar), '')                         as restaurant_url,
        nullif(trim(address::varchar), '')                      as address
    from source

),

-- pull the number out of text such as '50+ ratings', '1K+ ratings'
parsed as (

    select
        *,
        try_to_decimal(rating_raw, 5, 2)                                          as rating_num,
        try_to_decimal(regexp_substr(rating_count_raw, '[0-9]+([.][0-9]+)?'), 12, 2) as rating_count_num,

        -- remove the rupee symbol and commas: '₹ 1,200' -> 1200
        try_to_decimal(
            regexp_substr(replace(cost_raw, ',', ''), '[0-9]+([.][0-9]+)?'),
            12, 2
        )                                                                         as cost_inr
    from trimmed

)

select
    restaurant_id,
    restaurant_name,

    -- 'Koramangala, Bangalore' -> area = Koramangala, city = Bangalore
    case
        when city_raw like '%,%' then initcap(trim(split_part(city_raw, ',', 1)))
    end                                                         as area,
    initcap(trim(split_part(city_raw, ',', -1)))                as city,

    -- '--' and anything outside 0 to 5 become null
    case when rating_num between 0 and 5 then rating_num end    as restaurant_avg_rating,

    -- '1K+ ratings' -> 1000, '50+ ratings' -> 50, 'Too Few Ratings' -> null
    case
        when rating_count_raw like '%K%' then rating_count_num * 1000
        else rating_count_num
    end::integer                                                as min_rating_count,

    -- cost in rupees, as a number
    cost_inr,

    cuisine,
    trim(split_part(cuisine, ',', 1))                           as primary_cuisine,

    -- keep only values that contain a digit
    case when regexp_like(licence_raw, '.*[0-9].*') then licence_raw end as licence_no,

    restaurant_url,
    address

from parsed