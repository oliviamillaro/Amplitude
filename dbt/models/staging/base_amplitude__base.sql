-- Saved as an incremental table so raw JSON is only unpacked once
{{
    config(
        materialized='incremental',
        incremental_strategy='append'
    )
}}

with raw as (
    select *
    from {{ source('amplitude', 'raw') }} as src
    {% if is_incremental() %}
        -- Only process new files before unpacking JSON (aliases tell Snowflake which table to check)
        where src.file_last_modified > (
            select max(existing.file_last_modified)
            from {{ this }} as existing
        )
    {% endif %}
)

, parsed as (
    select
        -- Unpack top-level fields from the raw JSON column and cast to proper data types
        json_data:uuid::string as uuid
        , json_data:amplitude_id::number as amplitude_id
        , json_data:user_id::string as user_id
        , json_data:session_id::number as session_id
        , json_data:event_id::number as event_id
        , json_data:event_time::timestamp as event_time
        , json_data:event_type::string as event_type
        , json_data:country::string as country
        , json_data:city::string as city
        , json_data:os_name::string as os_name
        , json_data:device_type::string as device_type
        , json_data:device_family::string as device_family
        , json_data:ip_address::string as ip_address
        -- Unpack nested event and user properties
        , json_data:event_properties:"[Amplitude] Page URL"::string as page_url
        , json_data:event_properties:"[Amplitude] Page Title"::string as page_title
        , json_data:event_properties:"[Amplitude] Element Text"::string as element_text
        , json_data:user_properties:initial_referring_domain::string as initial_referring_domain
        -- Keep file timestamp so future incremental runs know where to pick up from
        , file_last_modified
    from raw
)

select * from parsed