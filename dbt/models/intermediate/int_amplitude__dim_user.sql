-- Incremental table (SCD Type 1): updates returning users in place on amplitude_id
{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='amplitude_id'
    )
}}

with stg as (
    select *
    from {{ ref('stg_amplitude__base') }} as src
    {% if is_incremental() %}
        -- Filter on file_last_modified (safer than event_time, which can be skewed by user device clocks)
        where src.file_last_modified > (
            select max(existing.file_last_modified)
            from {{ this }} as existing
        )
    {% endif %}
)

select
    amplitude_id -- Used as primary key (instead of user_id) to stitch anonymous and logged-in activity
    , user_id
    , country
    , city
    , ip_address
    , file_last_modified
from stg
-- Keep 1 latest row per user so Snowflake MERGE does not fail on duplicate keys in the same batch
qualify row_number() over (
    partition by amplitude_id
    order by file_last_modified desc, event_time desc
) = 1