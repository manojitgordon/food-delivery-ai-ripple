-- models/staging/stg_users.sql
-- One clean row per user
-- NAME, EMAIL and PASSWORD are left out on purpose (personal / sensitive data)

with source as (

    -- columns are listed one by one so sensitive ones are never picked up
    select
        _idx,
        user_id,
        age,
        gender,
        marital_status,
        occupation,
        monthly_income,
        education,
        family_size
    from {{ source('raw', 'users') }}
    where user_id is not null
    -- keep one row per user: the latest loaded
    qualify row_number() over (partition by user_id order by _idx desc) = 1

),

cleaned as (

    select
        user_id,
        try_to_number(trim(age::varchar))               as age_num,
        upper(trim(gender::varchar))                    as gender_raw,
        nullif(trim(marital_status::varchar), '')       as marital_status,
        nullif(trim(occupation::varchar), '')           as occupation,

        -- kept as text because it may be a range such as '10001 to 25000'
        nullif(trim(monthly_income::varchar), '')       as monthly_income_band,

        nullif(trim(education::varchar), '')            as education,
        try_to_number(trim(family_size::varchar))       as family_size
    from source

)

select
    user_id,

    -- ages outside 10 to 100 are treated as errors
    case when age_num between 10 and 100 then age_num end as age,

    case
        when gender_raw in ('M', 'MALE')   then 'Male'
        when gender_raw in ('F', 'FEMALE') then 'Female'
        else nullif(initcap(gender_raw), '')
    end                                                 as gender,

    marital_status,
    occupation,
    monthly_income_band,
    education,
    family_size

from cleaned