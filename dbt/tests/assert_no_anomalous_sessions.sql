-- Warning-only custom singular test: flags sessions with more than 10 events in 0 mins (likely bots) or lasting over 24 hours (1440 mins) without failing the daily pipeline
{{ config(severity = 'warn') }}

select
    session_key
    , session_id
    , amplitude_id
    , event_count
    , session_duration_minutes
    -- Labels why the session was flagged for easier QA review
    , case
        when session_duration_minutes = 0 and event_count > 10 then 'bot_like_burst'
        when session_duration_minutes > 1440 then 'over_24_hours'
    end as anomaly_reason
from {{ ref('session_aggregations') }}
where (session_duration_minutes = 0 and event_count > 10)
    or session_duration_minutes > 1440