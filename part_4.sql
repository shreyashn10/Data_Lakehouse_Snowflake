-- Select the database
USE DATABASE assignment_1;

-- Count records with a null category title
SELECT COUNT(1)
FROM table_youtube_final
WHERE category_title IS NULL;

-- Total views by category
SELECT category_title, SUM(view_count) AS total_views
FROM table_youtube_final
WHERE category_title NOT IN ('Music', 'Entertainment')
GROUP BY category_title
ORDER BY total_views DESC;

-- Total views by country and category
SELECT country, category_title, SUM(view_count) AS total_views
FROM table_youtube_final
WHERE category_title NOT IN ('Music', 'Entertainment')
GROUP BY country, category_title
ORDER BY country, total_views DESC;

-- Category totals with countries ranked by views
SELECT category_title,
       SUM(ctry_views) AS total_views,
       LISTAGG(country || ' (= ' || TO_VARCHAR(ctry_views) || ' views)', ' || ')
           WITHIN GROUP (ORDER BY ctry_views DESC, country) AS countries_by_views
FROM (
    SELECT category_title, country, SUM(view_count) AS ctry_views
    FROM table_youtube_final
    WHERE category_title IS NOT NULL
      AND category_title NOT IN ('Music', 'Entertainment')
    GROUP BY category_title, country
)
GROUP BY category_title
ORDER BY total_views DESC;

-- Leading categories by year, 2020–2025
SELECT year,
       category_title,
       COUNT(*) AS leading_in_countries,
       SUM(total_views) AS sum_top_views
FROM (
    SELECT year, country, category_title, total_views,
           ROW_NUMBER() OVER (
               PARTITION BY year, country
               ORDER BY total_views DESC
           ) AS rnk
    FROM (
        SELECT country,
               category_title,
               EXTRACT(YEAR FROM trending_date) AS year,
               SUM(view_count) AS total_views
        FROM table_youtube_final
        WHERE category_title NOT IN ('Music', 'Entertainment')
          AND trending_date >= DATE '2020-01-01'
          AND trending_date < DATE '2026-01-01'
        GROUP BY country, category_title, year
    )
)
WHERE rnk = 1
GROUP BY year, category_title
ORDER BY year, leading_in_countries DESC, sum_top_views DESC;
