-- View that handles cleaning rules separately from raw JSON unpacking in base
with base as (
    select * from {{ ref('base_amplitude__base') }}
)

, renamed as (
    select
        uuid
        , amplitude_id
        , user_id
        , session_id
        , event_id
        , event_time
        -- Strips '[Amplitude]' prefix and formats event names into lowercase snake_case
        , lower(replace(trim(replace(event_type, '[Amplitude]', '')), ' ', '_')) as event_type
        , country
        , city
        , os_name
        , device_type
        , device_family
        , ip_address
        , page_url
        , page_title
        , element_text
        -- Converts literal 'EMPTY' strings into true SQL NULLs
        , nullif(initial_referring_domain, 'EMPTY') as initial_referring_domain
        -- Passes through for downstream incremental models
        , file_last_modified
    from base
)

select * from renamed