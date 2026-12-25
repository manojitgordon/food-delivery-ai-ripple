-- models/marts/fct_reviews.sql
-- One row per review: all stg_reviews columns, loaded incrementally

{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='review_id',
        on_schema_change='append_new_columns'
    )
}}

select
    -- keys
    review_id,
    order_id,           -- joins to fct_orders
    user_id,            -- joins to dim_customer
    restaurant_id,      -- joins to dim_restaurants
    review_date,        -- joins to dim_date.date_day

    -- review
    review_rating,
    review_comment

from {{ ref('stg_reviews') }}

{% if is_incremental() %}
-- after the first run: only new reviews, plus the last 3 days again
where review_date >= (
    select dateadd(day, -3, coalesce(max(review_date), '1900-01-04'::date))
    from {{ this }}
)
{% endif %}