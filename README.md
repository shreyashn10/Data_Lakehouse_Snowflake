YOUTUBE TRENDING DATA LAKEHOUSE WITH SNOWFLAKE
==============================================

Project overview
----------------
This repository contains a Snowflake data-lakehouse assignment that ingests,
cleans, and analyses a multi-country YouTube Trending Videos dataset.

The report describes daily trending videos from 12 August 2020 through
15 April 2024 for ten countries: India, the United States, Great Britain,
Germany, Canada, France, Brazil, Mexico, South Korea, and Japan. These dates
describe the reported dataset, rather than a date restriction on ingestion.

Trending records are stored as CSV files and regional category mappings are
stored as JSON files. The source files are placed in Azure Blob Storage and
queried from Snowflake through an external stage.

High-level data flow
--------------------

  YouTube Trending CSV and category JSON files
                    |
                    v
          Azure Blob Storage container
                    |
                    v
        Snowflake external stage
             stage_assignment
                    |
                    v
      External tables for CSV and JSON
        ex_table_youtube_trending
        ex_table_youtube_category
                    |
                    v
       Materialized Snowflake tables
          table_youtube_trending
          table_youtube_category
                    |
                    v
        Joined analytical table
          table_youtube_final
                    |
                    v
       Cleaning, analysis, and business findings

Repository contents
-------------------

Report_Assignment_1_Shreyash_Narayane.pdf
  Handover report describing the ingestion pipeline, transformations, cleaning
  operations, analytical queries, results, and business recommendation.

part_1.sql
  Creates the Snowflake database and Azure-backed stage, defines external CSV
  and JSON tables, materializes the source data, and joins the trending and
  category datasets into table_youtube_final.

part_2.sql
  Profiles and cleans table_youtube_final. It repairs missing category titles,
  removes invalid '#NAME?' video IDs, identifies lower-ranked duplicate rows with
  ROW_NUMBER(), deletes those duplicates, and validates the final row count.

part_3.sql
  Contains analytical queries for country-level rankings, BTS-related videos,
  monthly top videos and like ratios, leading categories by country, and the
  channel title associated with the most distinct videos in the dataset.

part_4.sql
  Contains executable business-analysis SQL against table_youtube_final. It
  checks for null category titles, sums views by category and by country and
  category, lists countries by views within each category, and counts annual
  country leaders. Category comparisons exclude Music and Entertainment.
  The report provides the interpretation and recommendation.

Snowflake objects
-----------------

Database
  assignment_1

Stage
  stage_assignment

External tables
  ex_table_youtube_trending
  ex_table_youtube_category

Internal tables
  table_youtube_trending
  table_youtube_category
  table_youtube_final
  table_youtube_duplicates

Core table model
----------------

table_youtube_trending includes:
  video_id, title, channelid, channeltitle, publishedat, trending_date,
  view_count, likes, dislikes, comment_count, categoryid, country

table_youtube_category includes:
  country, category_id, category_title

table_youtube_final adds:
  id              UUID generated with UUID_STRING()
  category_title  joined by country and category ID

The LEFT JOIN used to build table_youtube_final preserves all trending rows,
even where a regional category lookup is initially missing.

Execution order
---------------

1. Upload the regional CSV and JSON source files to an Azure Blob Storage
   container.

2. Open part_1.sql and replace the stage URL and credentials with values for
   your own Azure environment.

3. Run part_1.sql in Snowflake with an available warehouse and the privileges
   needed to create the database, stage, and tables. After its database
   creation and USE DATABASE statements, ensure a current schema is selected
   before continuing; the scripts do not issue USE SCHEMA or USE WAREHOUSE.
   The script uses CREATE OR REPLACE DATABASE and recreates its tables;
   rerunning it replaces the database and resets the workflow. For the
   original dataset, the recorded counts are:

     table_youtube_trending   2,667,041 rows
     table_youtube_category         311 rows
     table_youtube_final      2,667,041 rows before cleaning

4. Run part_2.sql once. It mutates table_youtube_final, so rerunning only part
   of the script may produce different counts. Expected cleaning results are:

     Missing category title category ID       29
     Missing titles updated                1,563
     Invalid '#NAME?' records deleted     32,081
     Lower-ranked duplicate rows deleted  37,466
     Final cleaned row count            2,597,494

5. Run part_3.sql after cleaning. The analysis expects table_youtube_final to
   contain the cleaned data.

6. Run part_4.sql after cleaning to produce the business-analysis result sets.
   Read the report for the interpretation and recommendation. Its annual
   results cover the available 2020-2024 data; the current SQL permits dates
   from 1 January 2020 through 31 December 2025.

The counts above are recorded results for the original input, not assertions
enforced by the scripts. The source CSV and JSON files are not bundled here.

Data-cleaning logic
-------------------

The cleaning workflow performs the following checks and corrections:

* Finds category names mapped to more than one distinct category ID in
  table_youtube_category; repeated mappings across countries alone do not
  meet this condition. The report identifies Comedy.
* Identifies category names appearing in only one country in
  table_youtube_category. The report identifies Nonprofits & Activism in the
  US; the query checks the category lookup, rather than trending records.
* Locates null or empty category titles in table_youtube_final and derives
  their replacement through scalar subqueries against the category lookup.
  For the original data, the missing ID is 29 and the replacement title is
  Nonprofits & Activism; neither value is hard-coded in the UPDATE.
* Lists titles of videos with a null or empty channel title, without repairing
  or deleting those rows.
* Deletes records whose video_id is '#NAME?'.
* Treats rows sharing video_id, country, and trending_date as duplicates.
* Orders each duplicate group by view_count DESC, stores rows with
  ROW_NUMBER() > 1 in table_youtube_duplicates, and deletes them by UUID id.
  With non-null view counts this retains a highest-view row; ties have no
  secondary ordering, so a removed row can have the same count as the survivor.

Key analysis queries
--------------------

part_3.sql answers the following questions:

* What are the three most-viewed Gaming videos per country on 1 April 2024?
* How many distinct videos have the case-insensitive substring 'BTS' anywhere
  in the title in each country? This is not a whole-word search.
* What is the most-viewed video per country and month in 2024, and what is its
  likes-to-views percentage?
* Which category has the most distinct videos per country from 2022 onward,
  and what percentage of that country's distinct videos does it represent?
* Which channel title is associated with the most distinct video IDs across
  all countries and dates in the trending dataset?

The monthly query selects the highest-view trending row per country and
month, rather than summing monthly views. Its likes_ratio is
ROUND(likes / NULLIF(view_count, 0) * 100, 2), so zero views produce a null
ratio. The category query uses trending years >= 2022, displays trimmed,
lowercase category titles, and excludes null category titles from both its
category counts and country totals. The channel query groups by channeltitle,
rather than channelid, so channels sharing a title are combined. These queries
describe videos observed trending, rather than every upload by a channel.

The reported result for the last query is Vijay Television with 2,049 distinct
videos.

Business analysis and finding
-----------------------------

part_4.sql produces four category comparisons after its null-title check:

* Total SUM(view_count) by category over all available dates and countries.
* Total SUM(view_count) by country and category, ordered by country and views.
* One row per category with its total views and a LISTAGG of country totals,
  ordered by descending views and then country code within the list.
* Annual country leaders for trending_date >= '2020-01-01' and
  trending_date < '2026-01-01'. ROW_NUMBER() selects one category per year
  and country by summed views. The output groups these winners by year and
  category: leading_in_countries counts countries won, while sum_top_views
  sums views only in those winning countries, not in every country.

All four comparisons exclude Music and Entertainment. The first three have
no date filter. The annual query returns only categories that win at least
one country in a year and does not generate rows for years without data.

The report evaluates categories for a new globally oriented YouTube channel
while excluding Music and Entertainment. It reports roughly 472 billion
summed views for Gaming, 404 billion for People & Blogs, and 347 billion for
Sports. Gaming leads in eight countries in 2022; in the partial 2024 data,
People & Blogs leads in five countries, Gaming in three, and Sports in two.
The report recommends Gaming based on its overall view totals and historical
cross-country performance, while noting
that People & Blogs can be regionally concentrated and Sports can depend on
local interests and major events. This is the report's interpretation; the
SQL returns supporting aggregates and does not guarantee that Gaming leads
in every country or that a new channel will succeed.

Known limitations
-----------------

* The SQL assumes source filenames begin with a two-letter country code.
* External-table refresh is disabled; newly uploaded files require an explicit
  refresh or recreation workflow.
* The missing-category UPDATE assumes exactly one distinct missing category
  ID and one matching lookup row. Multiple results can cause a scalar-subquery
  error; this is not a general per-row category repair for arbitrary datasets.
* A comment in part_2.sql gives 2,597,494 for the non-null title count before
  deletions. That is the final cleaned count; at that earlier point, the
  original data should still contain 2,667,041 rows after category repair.
* ROW_NUMBER() rankings by views or category counts do not specify tie
  breakers. Null view counts are not explicitly excluded or assigned a
  NULLS FIRST/LAST order, so their ranking depends on Snowflake settings.
* Part 4 sums stored video view counts across trending snapshots and countries.
  A video can appear on multiple dates and in multiple countries; these sums
  are not deduplicated lifetime views, daily view gains, or unique audiences.
* The reported data starts in August 2020 and ends on 15 April 2024, so both
  endpoint years are partial. The annual Part 4 filter allows 2025 but does
  not imply that 2025 data exists in the reported dataset.

Author and academic context
---------------------------

Author: Shreyash Narayane

Course: 94693 - Big Data Engineering

Program: Master of Data Science and Innovation

University/Institution: University of Technology Sydney

Term: Spring 2025

Google Drive Assignment link: https://docs.google.com/document/d/1uMOXHb7l_3FgHqYELd8URxId4m4yE8Ei/edit
