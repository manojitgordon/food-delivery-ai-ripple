-- models/marts/dim_restaurant.sql
-- One row per restaurant: all stg_restaurants columns plus reporting labels

with restaurants as (

    select * from {{ ref('stg_restaurant') }}

)

select
    -- all columns from 
    restaurant_id,
    coalesce(restaurant_name, 'Unknown')    as restaurant_name,
    area,
    coalesce(city, 'Unknown')               as city,
    restaurant_avg_rating,
    min_rating_count,
    cost_inr,
    cuisine,
    coalesce(primary_cuisine, 'Unknown')    as primary_cuisine,
    licence_no,
    restaurant_url,
    address,

    -- added columns
    case
        when restaurant_avg_rating is null then 'Not rated'
        when restaurant_avg_rating >= 4.5  then 'Excellent (4.5+)'
        when restaurant_avg_rating >= 4.0  then 'Good (4.0 to 4.4)'
        when restaurant_avg_rating >= 3.0  then 'Average (3.0 to 3.9)'
        else 'Poor (below 3.0)'
    end                                     as rating_band,

    case
        when cost_inr is null then 'Unknown'
        when cost_inr < 200   then 'Budget (below 200)'
        when cost_inr < 500   then 'Mid-range (200 to 499)'
        else 'Premium (500+)'
    end                                     as cost_band

from restaurants