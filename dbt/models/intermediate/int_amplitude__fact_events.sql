-- Event-level view
with base as (
    select * from {{ ref('stg_amplitude__base') }}
)

select
    uuid
    , amplitude_id
    , session_id
    , event_id
    , event_time
    , event_type
    , device_type
    , os_name
    , page_url
    , page_title
    , element_text
    , initial_referring_domain
    , file_last_modified -- Passed through as the incremental watermark for session_aggregations
from base
where uuid is not null