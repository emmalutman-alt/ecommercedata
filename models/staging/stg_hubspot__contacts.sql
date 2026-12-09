select
    {{ to_id('id') }}                                     as contact_id,
    {{ norm_email('property_email') }}                    as email,
    property_firstname                                    as first_name,
    property_lastname                                     as last_name,
    property_phone                                        as phone:bigint::text as phone,
    property_company                                      as company,
    property_jobtitle                                     as job_title,
    property_city                                         as city,
    property_state                                        as state,
    property_country                                      as country,
    {{ to_ts('property_createdate') }}                    as created_at,
    property_lifecyclestage                               as lifecycle_stage,
    property_hs_analytics_source                          as original_source,
    property_hs_analytics_source_data_1                   as original_source_detail_1,
    property_hs_analytics_source_data_2                   as original_source_detail_2,
    {{ to_ts('property_hs_analytics_first_timestamp') }}  as first_seen_at,
    property_hs_latest_source                             as latest_source,
    property_hs_latest_source_data_1                      as latest_source_detail_1,
    {{ to_ts('property_hs_latest_source_timestamp') }}    as latest_source_at,
    {{ to_ts('property_hs_v_2_date_entered_lead') }}      as became_lead_at,
    {{ to_ts('property_hs_v_2_date_entered_customer') }}  as became_customer_at,
    property_hs_object_source_label                       as record_source
from {{ source('hubspot', 'contact') }}
where not coalesce(_fivetran_deleted, false)
  and not coalesce(is_deleted, false)

