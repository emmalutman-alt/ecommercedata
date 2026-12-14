# gsheet_ad_reporting

dbt models that turn ad platform exports uploaded to Google Sheets into the same
cross-platform tables as Fivetran's Ad Reporting package
([fivetran/dbt_ad_reporting](https://github.com/fivetran/dbt_ad_reporting)).

Platforms: Amazon Ads, Facebook (Meta) Ads, Google Ads, TikTok Ads.

## How it works

```
Google Sheet (one per platform)
  -> Fivetran Google Sheets connection (one per sheet)
  -> stg_gsheet_ads__<platform>      map export headers to standard columns, clean, dedupe
  -> int_gsheet_ads__unioned         stack all platforms
  -> gsheet_ad_reporting__account_report
     gsheet_ad_reporting__campaign_report
     gsheet_ad_reporting__ad_group_report
     gsheet_ad_reporting__ad_report
```

Every report has the same columns as its Ad Reporting counterpart:
`source_relation, date_day, platform, account_id, account_name, campaign_id,
campaign_name, [ad_group_id, ad_group_name, ad_id, ad_name,] clicks,
impressions, spend, conversions, conversions_value`.
Platform values match the package (`amazon_ads`, `facebook_ads`, `google_ads`, `tiktok_ads`),
so dashboards built on the package work on these tables too.

## Setup

1. **Export each platform at the ad level, by day**, and paste into its own Google Sheet:
   - Google Ads: Ads report segmented by Day, with Customer ID, Campaign ID, Ad group ID, Ad ID.
   - Meta: Ads Manager, Ads tab, Breakdown by Day, with Account/Campaign/Ad set/Ad IDs.
   - TikTok: custom report at Ad level with Day, including IDs.
   - Amazon: Sponsored Products "Advertised product" report, Daily.
   Campaign-level exports also work; they just won't appear in the ad group and ad reports.
2. **Format ID columns as Plain text in Sheets before pasting.** Meta and TikTok IDs
   are 17-19 digits and Sheets rounds them, which breaks matching.
3. **Create one Fivetran Google Sheets connection per sheet** and note the
   destination schema and table name.
4. **Set the vars in `dbt_project.yml`**: schema/table per platform, turn off any
   platform you don't upload, and set the Amazon account id/name.
5. **Check the column mapping** at the top of each `models/staging/stg_gsheet_ads__*.sql`.
   The left side of each line is the column name Fivetran created from the sheet
   header (snake_case, e.g. "Conv. value" -> `conv_value`). Run
   `select * from <schema>.<table> limit 1` and fix any names that differ.
   Use `null` for columns your export doesn't have.
6. `dbt deps && dbt build`

## What the cleaning handles

- `$`, commas, `%` and `--` in number columns
- "Total" rows at the bottom of exports, and blank rows
- Missing IDs (falls back to names, e.g. Amazon campaigns)
- Overlapping uploads: if the same day/campaign/ad appears twice, the row furthest
  down the sheet wins. Turn off with `gsheet_ads__deduplicate: false`.

## Things to decide with the customer

- **What counts as a conversion.** The Fivetran packages count purchases, leads and
  custom pixel events for Meta. Map whichever export column matches their definition,
  and keep it consistent across uploads.
- **Attribution windows.** Amazon console exports default to 7-day for Sponsored
  Products; Meta and TikTok use the account's attribution setting at export time.
  Changing windows between uploads makes trends unreliable.
- **Currency.** Spend is taken as-is. If accounts use different currencies, convert
  before comparing platforms.
- **Dates.** ISO dates (2026-12-01) work everywhere. For other formats, replace
  `gsheet_ads_to_date` in `macros/gsheet_ads_helpers.sql` with your warehouse's
  parse function (e.g. `to_date(col, 'Mon DD, YYYY')` on Snowflake).

## Not included

The keyword, search term, URL and country/region reports from Ad Reporting need
extra breakdowns that standard UI exports don't usually include. They can be added
the same way if the customer uploads those exports.

## Moving to the live connectors later

When the customer connects the ad platforms directly in Fivetran, install
`fivetran/ad_reporting` and point dashboards at `ad_reporting__*` instead of
`gsheet_ad_reporting__*`. Column names and platform values are the same.
