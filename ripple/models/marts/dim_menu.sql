-- models/marts/dim_menu.sql
-- One row per food item on a restaurant's menu, straight from stg_menu

select
    menu_item_key,      -- unique key
    menu_id,            -- repeats: one menu holds many food items
    restaurant_id,      -- joins to dim_restaurants
    food_id,            -- joins to dim_food
    cuisine,
    price_inr
from {{ ref('stg_menu') }}