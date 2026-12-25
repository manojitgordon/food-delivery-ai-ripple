-- models/marts/dim_date.sql
-- One row per day, from 2024-01-01 to 2026-12-31 (1,096 days)

{% set start_date = '2024-01-01' %}
{% set end_date = '2026-12-31' %}

with numbers as (

    -- 0, 1, 2, 3 ... more rows than needed, trimmed below
    select row_number() over (order by seq4()) - 1 as n
    from table(generator(rowcount => 5000))

),

days as (

    select dateadd(day, n, '{{ start_date }}'::date) as date_day
    from numbers
    where dateadd(day, n, '{{ start_date }}'::date) <= '{{ end_date }}'::date

)

select
    date_day,                                                   -- join key: 2024-01-15

    -- year, quarter, month
    year(date_day)                                              as year,
    quarter(date_day)                                           as quarter,
    'Q' || quarter(date_day) || ' ' || year(date_day)           as quarter_label,   -- Q1 2024
    month(date_day)                                             as month_number,
    to_char(date_day, 'MMMM')                                   as month_name,      -- January
    to_char(date_day, 'YYYY-MM')                                as year_month,      -- 2024-01
    date_trunc('month', date_day)::date                         as month_start_date,
    last_day(date_day)                                          as month_end_date,

    -- week (Monday to Sunday)
    weekiso(date_day)                                           as week_number,
    dateadd(day, 1 - dayofweekiso(date_day), date_day)::date    as week_start_date,

    -- day
    day(date_day)                                               as day_of_month,
    dayofweekiso(date_day)                                      as day_of_week,     -- 1 = Monday
    case dayofweekiso(date_day)
        when 1 then 'Monday'
        when 2 then 'Tuesday'
        when 3 then 'Wednesday'
        when 4 then 'Thursday'
        when 5 then 'Friday'
        when 6 then 'Saturday'
        when 7 then 'Sunday'
    end                                                         as day_name,
    dayofweekiso(date_day) in (6, 7)                            as is_weekend,

    -- Indian financial year (April to March)
    'FY' || year(dateadd(month, -3, date_day)) || '-'
        || right(year(dateadd(month, -3, date_day)) + 1, 2)     as financial_year,  -- FY2023-24
    quarter(dateadd(month, -3, date_day))                       as financial_quarter

from days