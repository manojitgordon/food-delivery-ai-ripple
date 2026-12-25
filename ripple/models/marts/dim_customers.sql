-- models/marts/dim_customer.sql
-- One row per customer: all stg_users columns plus buckets for reporting

with users as (

    select
        *,
        -- first number in the income text: '10001 to 25000' -> 10001
        try_to_number(regexp_substr(replace(monthly_income_band, ',', ''), '[0-9]+')) as income_number
    from {{ ref('stg_users') }}

),

income as (

    select
        *,
        -- 'Below 10000' means less than 10000, so step down by 1
        case
            when lower(monthly_income_band) like any ('below%', 'less%', 'under%', 'up to%', 'upto%')
                then income_number - 1
            else income_number
        end as income_floor
    from users

)

select
    -- all columns from stg_users
    user_id,
    age,
    coalesce(gender, 'Unknown')                 as gender,
    coalesce(marital_status, 'Unknown')         as marital_status,
    coalesce(occupation, 'Unknown')             as occupation,
    coalesce(monthly_income_band, 'Unknown')    as monthly_income_band,
    coalesce(education, 'Unknown')              as education,
    family_size,

    -- added columns
    case
        when age is null then 'Unknown'
        when age < 18    then 'Under 18'
        when age < 25    then '18-24'
        when age < 35    then '25-34'
        when age < 45    then '35-44'
        when age < 55    then '45-54'
        else '55+'
    end                                         as age_bucket,

    case
        when lower(monthly_income_band) like 'no%' or income_number = 0 then 'No income'
        when income_floor is null  then 'Unknown'
        when income_floor < 10000  then 'Low (below 10,000)'
        when income_floor < 25000  then 'Lower-middle (10,000 to 24,999)'
        when income_floor < 50000  then 'Middle (25,000 to 49,999)'
        else 'High (50,000+)'
    end                                         as income_bucket,

    case
        when family_size is null or family_size < 1 then 'Unknown'
        when family_size = 1  then 'Single (1)'
        when family_size = 2  then 'Couple (2)'
        when family_size <= 4 then 'Small family (3-4)'
        else 'Large family (5+)'
    end                                         as family_size_bucket

from income