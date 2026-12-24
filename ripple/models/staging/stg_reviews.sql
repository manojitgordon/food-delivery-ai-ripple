-- models/staging/stg_reviews.sql
-- One clean row per review

with source as (

    select *
    from {{ source('raw', 'reviews') }}
    where review_id is not null
    -- keep one row per review: the latest date
    qualify row_number() over (partition by review_id order by review_date desc nulls last) = 1

),

cleaned as (

    select
        review_id,
        order_id,
        user_id,
        restaurant_id,

        try_to_decimal(trim(rating::varchar), 5, 2)             as rating_num,

        -- turn line breaks and repeated spaces into one space, blanks into nulls
        nullif(trim(regexp_replace(comment::varchar, '[[:space:]]+', ' ')), '') as review_comment,

        try_to_date(review_date::varchar)                       as review_date
    from source

)

select
    r.review_id,
    r.order_id,
    r.user_id,
    r.restaurant_id,

    -- '--' and anything outside 0 to 5 become null
    case when r.rating_num between 0 and 5 then rating_num end    as review_rating,

    r.review_comment,
    r.review_date,
    ref.city as resturant_city

    from cleaned as r left join {{ref('stg_restaurant') }} as res
    on r.restaurant_id = res.restaurant_id
    where res.review_comment is not null 