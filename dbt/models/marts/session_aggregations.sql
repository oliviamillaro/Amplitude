-- Incremental session-level marts table: recalculates full sessions when new events arrive (sessions split across hourly files or midnight)
{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='session_key'
    )
}}

with fact_events as (
    select *
    from {{ ref('int_amplitude__fact_events') }} as src
    -- Excludes out-of-session events (also guarded by a not_null test)
    where src.session_id is not null
    {% if is_incremental() %}
        -- Find any session_id with new events in the latest file, then pull its full event history so sessions spanning midnight are re-aggregated correctly
        and src.session_id in (
            select distinct new_events.session_id
            from {{ ref('int_amplitude__fact_events') }} as new_events
            where new_events.session_id is not null
                and new_events.file_last_modified > (
                    select max(existing.file_last_modified)
                    from {{ this }} as existing
                )
        )
    {% endif %}
)

, dim_user as (
    select * from {{ ref('int_amplitude__dim_user') }}
)

, aggregated as (
    select
        -- Surrogate key prevents cross-user session_id collisions and handles null device_type safely in merges
        {{ dbt_utils.generate_surrogate_key(['f.session_id', 'f.amplitude_id', 'f.device_type']) }} as session_key
        , f.session_id
        , f.amplitude_id
        , u.country
        , u.city
        , f.device_type
        , count(*) as event_count
        , min(f.event_time) as session_start_time
        , max(f.event_time) as session_end_time
        -- Calculates session length in minutes (sub-second bounces round to 0.0)
        , round(datediff('second', min(f.event_time), max(f.event_time)) / 60, 2) as session_duration_minutes
        -- Tracks the latest file timestamp that contributed to this session
        , max(f.file_last_modified) as file_last_modified
    from fact_events as f
    -- Bringw in user location
    left join dim_user as u
        on f.amplitude_id = u.amplitude_id
    group by
        f.session_id
        , f.amplitude_id
        , u.country
        , u.city
        , f.device_type
)

select * from aggregated