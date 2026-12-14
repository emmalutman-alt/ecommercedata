{{ config(enabled=var('gsheet_ads__facebook_ads_enabled', true)) }}

/*
  Meta (Facebook) Ads Manager export -> standardized ad reporting columns.

  Expected export: Ads Manager > Ads tab, Breakdown > By Time > Day, with the
  ID columns added (Account ID, Campaign ID, Ad set ID, Ad ID), exported and
  pasted into a Google Sheet.

  IMPORTANT: Meta IDs are ~17 digits. Format the ID columns as Plain text in
  Google Sheets before pasting, or Sheets rounds them and IDs stop matching.

  Package parity: the Fivetran facebook_ads package uses inline link clicks as
  "clicks", and counts purchases + leads + custom pixel events as conversions.
  Here, map whichever export columns match how the customer defines them.
  EDIT THE LEFT SIDE of each line below to match your table's column names.
*/

with source as (
    select * from {{ source('gsheet_facebook_ads', 'facebook_ads') }}
),

mapped as (
    select
        day                         as raw_date_day,
        account_id                  as raw_account_id,
        account_name                as raw_account_name,
        campaign_id                 as raw_campaign_id,
        campaign_name               as raw_campaign_name,
        ad_set_id                   as raw_ad_group_id,      -- ad sets = ad groups
        ad_set_name                 as raw_ad_group_name,
        ad_id                       as raw_ad_id,
        ad_name                     as raw_ad_name,
        link_clicks                 as raw_clicks,           -- "Link clicks"
        impressions                 as raw_impressions,
        amount_spent_usd            as raw_spend,            -- "Amount spent (USD)"
        purchases                   as raw_conversions,
        purchases_conversion_value  as raw_conversions_value,
        {{ gsheet_ads_row_order(source('gsheet_facebook_ads', 'facebook_ads')) }} as _row
    from source
),

{{ gsheet_ads_standardize('mapped', 'facebook_ads') }}
