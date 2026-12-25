-- models/marts/dim_food.sql
-- One row per food item, straight from stg_food

select
    food_id,
    food_name,
    food_type
from {{ ref('stg_food') }}