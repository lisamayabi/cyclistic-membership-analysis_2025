--step 1: create raw data table

CREATE TABLE cyclistic_raw (
    ride_id TEXT,
    rideable_type TEXT,
    started_at TIMESTAMP,
    ended_at TIMESTAMP,
    start_station_name TEXT,
    start_station_id TEXT,
    end_station_name TEXT,
    end_station_id TEXT,
    start_lat DOUBLE PRECISION,
    start_lng DOUBLE PRECISION,
    end_lat DOUBLE PRECISION,
    end_lng DOUBLE PRECISION,
    member_casual TEXT
);

--step 2: verify january records

SELECT COUNT(*) AS total_rides
FROM PUBLIC.cyclistic_raw;

--step 3: preview imported data

SELECT *
FROM public.cyclistic_raw
LIMIT 10;

--step 4:validate january import

SELECT
	COUNT(*) AS total_rides,
	COUNT(DISTINCT ride_id) AS unique_rides,
	MIN(started_at) AS earliest_ride,
	MAX (ended_at) AS latest_ride
FROM public.cyclistic_raw;

-- step 5: Bulk import of remaining monthly datasets
-- February to December 2025 imported using PowerShell
-- and PostgreSQL's \copy command.
-- All 12 monthly datasets combined into cyclistic_raw.

--step 6: validate combined dataset

SELECT 
	COUNT(*) AS total_rides,
	COUNT(DISTINCT ride_id) AS unique_rides,
	COUNT(ride_id) - COUNT(DISTINCT ride_id) AS duplicate_ids,
	COUNT(*) - COUNT(ride_id) AS missing_ids,
	MIN(started_at) AS earliest_trip,
	MAX(ended_at) AS latest_trip
FROM public.cyclistic_raw;

--step 7:check monthly distribution

SELECT
    DATE_TRUNC('month', started_at) AS ride_month,
    COUNT(*) AS total_rides
FROM public.cyclistic_raw
GROUP BY ride_month
ORDER BY ride_month;

-- STEP 8: Identify rides outside the study period

SELECT 
    EXTRACT(YEAR FROM started_at) AS year,
    COUNT(*) AS total_rides
FROM public.cyclistic_raw
WHERE EXTRACT(YEAR FROM started_at) != 2025
GROUP BY year;

-- STEP 9: Identify missing values

SELECT 
    COUNT(*) - COUNT(ride_id) AS missing_ids,
    COUNT(*) - COUNT(rideable_type) AS missing_type,
    COUNT(*) - COUNT(started_at) AS missing_start_time,
    COUNT(*) - COUNT(ended_at) AS missing_end_time,
    COUNT(*) - COUNT(start_station_name) AS missing_start_station_name,
    COUNT(*) - COUNT(start_station_id) AS missing_start_station_id,
    COUNT(*) - COUNT(end_station_name) AS missing_end_station_name,
    COUNT(*) - COUNT(end_station_id) AS missing_end_station_id,
    COUNT(*) - COUNT(start_lat) AS missing_start_lat,
    COUNT(*) - COUNT(start_lng) AS missing_start_lng,
    COUNT(*) - COUNT(end_lat) AS missing_end_lat,
    COUNT(*) - COUNT(end_lng) AS missing_end_lng,
    COUNT(*) - COUNT(member_casual) AS missing_member_type
FROM public.cyclistic_raw;

-- STEP 10: Check categorical consistency

SELECT
    rideable_type,
    member_casual,
    COUNT(*) AS total_rides
FROM public.cyclistic_raw
GROUP BY member_casual, rideable_type
ORDER BY total_rides;

-- STEP 11: Investigate trip durations

SELECT
    ROUND(MIN(EXTRACT(EPOCH FROM(ended_at - started_at)) / 60), 2) AS min_trip_duration,
	ROUND(MAX(EXTRACT(EPOCH FROM(ended_at - started_at)) / 60), 2) AS max_trip_duration,
	ROUND(AVG(EXTRACT(EPOCH FROM(ended_at - started_at)) / 60), 2) AS avg_trip_duration
FROM public.cyclistic_raw;

-- STEP 12.1: investigate negative trip durations

SELECT
	ride_id,started_at,ended_at,
	EXTRACT(EPOCH FROM(ended_at - started_at)) / 60 AS trip_duration
FROM public.cyclistic_raw
WHERE started_at > ended_at;

--step 12.2: adjust negative trip duration due to saylight saving

SELECT
    started_at,
    ended_at,
    ended_at - started_at AS original_duration,
    CASE
        WHEN started_at >= '2025-11-02 01:00:00'
            AND started_at < '2025-11-02 02:00:00'
            AND ended_at >= '2025-11-02 01:00:00'
            AND ended_at < started_at
        THEN ended_at - started_at + INTERVAL '1 hour'
        ELSE ended_at - started_at
    END AS adjusted_duration
FROM public.cyclistic_raw
WHERE ended_at < started_at;

-- STEP 12.3: Investigate zero-duration trips

SELECT
	rideable_type,
	member_casual,
	COUNT (*) AS zero_duration_rides
FROM public.cyclistic_raw
WHERE ended_at = started_at
GROUP BY rideable_type,member_casual;

--step 12.4:investigate extreme trip durations

SELECT
    ROUND(PERCENTILE_CONT(0.50) WITHIN GROUP
        (ORDER BY EXTRACT(EPOCH FROM (ended_at - started_at)) / 60)::numeric, 2)
        AS median_duration,
	ROUND(PERCENTILE_CONT(0.75) WITHIN GROUP
        (ORDER BY EXTRACT(EPOCH FROM (ended_at - started_at)) / 60)::numeric, 2)
        AS percentile_75,
	ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP
        (ORDER BY EXTRACT(EPOCH FROM (ended_at - started_at)) / 60)::numeric, 2)
        AS percentile_95,
	ROUND(PERCENTILE_CONT(0.99) WITHIN GROUP
        (ORDER BY EXTRACT(EPOCH FROM (ended_at - started_at)) / 60)::numeric, 2)
        AS percentile_99
FROM public.cyclistic_raw
WHERE ended_at > started_at;

--step 13:create cleaned dataset

CREATE TABLE public.cyclistic_clean AS
SELECT 
	*,
	EXTRACT(month FROM(started_at)) AS month_num,
	TO_CHAR(started_at, 'FMmonth') AS month_name,
	TO_CHAR(started_at, 'FMday') AS day,
	EXTRACT(hour FROM(started_at)) AS hour,
	CASE
		WHEN EXTRACT(ISODOW FROM started_at) IN (6,7)
			THEN 'Weekend'
		ELSE 'Weekday'
	END AS day_type,
	CASE
		WHEN EXTRACT(month FROM started_at) IN(12,1,2)
			THEN 'winter'
		WHEN EXTRACT(month FROM started_at) IN (3,4,5)
			THEN 'spring'
		WHEN EXTRACT(month FROM started_at) IN(6,7,8)
			THEN 'summer'
		WHEN EXTRACT(month FROM started_at) IN(9,10,11)
			THEN 'autumn'
		ELSE 'unknown'
	END AS ride_season,
	CASE
		WHEN EXTRACT(hour FROM started_at) BETWEEN 6 and 11
			THEN 'morning'
		WHEN EXTRACT(hour FROM started_at) BETWEEN 12 and 16
			THEN 'afternoon'
		WHEN EXTRACT(hour FROM started_at) BETWEEN 17 and 21
			THEN 'evening'
		ELSE 'night'
	END AS time_of_day,
	CASE
		WHEN start_station_id = end_station_id
			THEN 'round_trip'
		WHEN start_station_id IS NULL OR end_station_id IS NULL
			THEN 'undetermined'
		ELSE 'one_way'
	END AS trip_type,
	EXTRACT(EPOCH FROM (
    CASE
        WHEN started_at >= '2025-11-02 01:00:00'
            AND started_at < '2025-11-02 02:00:00'
            AND ended_at >= '2025-11-02 01:00:00'
            AND ended_at < started_at
        THEN ended_at - started_at + INTERVAL '1 hour'
        ELSE ended_at - started_at
    END
	)) / 60 AS trip_duration_minutes,
   CASE
    WHEN started_at >= '2025-11-02 01:00:00'
        AND started_at < '2025-11-02 02:00:00'
        AND ended_at >= '2025-11-02 01:00:00'
        AND ended_at < started_at
    THEN TRUE
    ELSE FALSE
	END AS dst_adjusted
FROM public.cyclistic_raw
WHERE started_at >= '2025-01-01'
    AND started_at < '2026-01-01';

--step 14;preview the cleaned table

SELECT *
FROM public.cyclistic_clean
LIMIT 100;

--step 15;validate the cleaned data
--step 15.1; count total records

SELECT 
	COUNT(*) AS total_rides
FROM public.cyclistic_clean;

--step 15.2;validate timeframe

SELECT 
	MIN(started_at) AS earlist_start_date
	MAX(ended_at) AS latest_end_date
FROM public.cyclistic_clean;

--step 15.3;check for negative values

SELECT
	started_at,
	ended_at,
	trip_duration_minutes
FROM public.cyclistic_clean
WHERE DATE_TRUNC('day', started_at) = '2025-11-02'
	AND  started_at > ended_at;

--step 15.3;check for zero values

SELECT
    started_at,
    ended_at,
    trip_duration_minutes
FROM public.cyclistic_clean
WHERE trip_duration_minutes <= 0;

--step 15.4;check for missing calculated_values

SELECT
    COUNT(*) - COUNT(month_num) AS missing_month_num,
    COUNT(*) - COUNT(month_name) AS missing_month_name,
    COUNT(*) - COUNT(day) AS missing_day,
    COUNT(*) - COUNT(hour) AS missing_hour,
    COUNT(*) - COUNT(day_type) AS missing_day_type,
    COUNT(*) - COUNT(ride_season) AS missing_season,
    COUNT(*) - COUNT(time_of_day) AS missing_time_of_day,
    COUNT(*) - COUNT(trip_type) AS missing_trip_type,
    COUNT(*) - COUNT(trip_duration_minutes) AS missing_duration,
    COUNT(*) - COUNT(dst_adjusted) AS missing_dst_flag,
    COUNT(*) FILTER (WHERE ride_season = 'unknown') AS unknown_seasons
FROM public.cyclistic_clean;
	 
--step 15.5;validate daylight saving adjustments

SELECT
	COUNT(*)FILTER
		(WHERE dst_adjusted = TRUE) AS adjusted_rides,
	COUNT(*) FILTER
		(WHERE started_at > ended_at) AS original_negative_rides,
	COUNT(*) FILTER
		(WHERE dst_adjusted = TRUE
			AND trip_duration_minutes <= 0) AS unsuccessful_adjustments
FROM public.cyclistic_clean;

 -- corrective measure
 
UPDATE public.cyclistic_clean
SET ride_season = 'autumn'
WHERE month_num IN (10, 11)
    AND ride_season = 'unknown';

-- step 16; validate the schema details

SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
AND table_name = 'cyclistic_clean'
ORDER BY ordinal_position;

--step 17;answer analytical business questions

--Q1.What proportion of Cyclistic's total rides
--is attributable to casual riders and annual members?

SELECT
	member_casual,
	COUNT(*) as total_rides,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),2) AS percentage_of_total
FROM public.cyclistic_clean
GROUP BY member_casual;

--Q2;How does journey duration differ between
--casual riders and annual members?

SELECT 
	member_casual,
	ROUND(AVG(trip_duration_minutes), 2) AS avg_duration, 
	ROUND(MIN(trip_duration_minutes), 5) AS min_duration, 
	ROUND(MAX(trip_duration_minutes), 2) AS max_duration,
	ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
	(ORDER BY trip_duration_minutes)::numeric, 2) AS median_duration
FROM public.cyclistic_clean
GROUP BY member_casual;

--calculating the difference

WITH trip_stats AS (
    SELECT
        member_casual,
        AVG(trip_duration_minutes) AS avg_duration,
        PERCENTILE_CONT(0.5) WITHIN GROUP
            (ORDER BY trip_duration_minutes)::numeric AS median_duration
    FROM public.cyclistic_clean
    GROUP BY member_casual
),
comparison AS (
    SELECT
        MAX(avg_duration) FILTER (WHERE member_casual = 'casual') AS casual_avg,
        MAX(avg_duration) FILTER (WHERE member_casual = 'member') AS member_avg,
        MAX(median_duration) FILTER (WHERE member_casual = 'casual') AS casual_median,
        MAX(median_duration) FILTER (WHERE member_casual = 'member') AS member_median
    FROM trip_stats
)
SELECT
    ROUND(casual_avg - member_avg, 2) AS avg_difference,
    ROUND((casual_avg - member_avg) / member_avg * 100, 2)
        AS avg_percentage_difference,
    ROUND(casual_median - member_median, 2) AS median_difference,
    ROUND((casual_median - member_median) / member_median * 100, 2)
        AS median_percentage_difference
FROM comparison;

--Q2.1; investigating extremely short journeys

SELECT 
	member_casual,
	COUNT(*) AS total_rides,
	CASE
		WHEN trip_duration_minutes * 60 < 10 
			THEN 'extremely short'
		WHEN trip_duration_minutes * 60 < 30 
			THEN 'very short'
		WHEN trip_duration_minutes * 60 < 60
			THEN 'short'
		ELSE 'standard'
	END AS duration_category
FROM public.cyclistic_clean
GROUP BY member_casual,duration_category;

-- Q2.2;percentage of rides under 60 secs

SELECT
	member_casual,
	COUNT(*) AS total_rides,
	COUNT(*) FILTER(WHERE trip_duration_minutes < 1) AS short_rides,
	ROUND(COUNT(*)FILTER(WHERE trip_duration_minutes < 1) * 100.0 / COUNT(*), 2) AS percentage
FROM public.cyclistic_clean
GROUP BY member_casual;

--Q2.3;investigate trip types under 60 sec

SELECT 
	member_casual,
	trip_type,
	rideable_type,
	COUNT(*) AS total_rides,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM public.cyclistic_clean
WHERE trip_duration_minutes * 60 < 60
GROUP BY member_casual,trip_type,rideable_type;

--create an analytical view- based on the analysus above

CREATE VIEW public.cyclistic_analysis AS
SELECT *
FROM public.cyclistic_clean
WHERE trip_duration_minutes >= 1;

--validate the created view

SELECT 
	COUNT (*) AS total_rides
FROM public.cyclistic_analysis

-- reasses Q1 AND Q2

SELECT
	member_casual,
	COUNT(*) AS total_rides,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage_of_total_rides,
	ROUND(AVG(trip_duration_minutes), 2) AS avg_trip_duration,
	ROUND(MIN(trip_duration_minutes), 2) AS min_trip_duration,
	ROUND(MAX(trip_duration_minutes), 2) AS max_trip_duration,
	ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP(ORDER BY trip_duration_minutes)::numeric, 2) AS median_trip_duration
FROM public.cyclistic_analysis
GROUP BY member_casual;

-- Q3;How does ride demand vary across seasons for
--casual riders and annual members?

SELECT 
	member_casual,
	ride_season,
	COUNT(*) AS total_rides,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS percentage
FROM public.cyclistic_analysis
GROUP BY member_casual,ride_season;

-- Q4; How do riding patterns differ between casual riders and 
--annual members across the days of the week?

SELECT 
	member_casual,
	day,
	COUNT(*) AS total_rides,
	ROUND(AVG(trip_duration_minutes), 2) AS avg_trip_duration,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER 
	(PARTITION BY member_casual), 2) AS percentage
FROM public.cyclistic_analysis
GROUP BY member_casual,day;

-- Q5; How do riding patterns differ between casual riders and 
--annual members across diff times of the day?

SELECT 
	member_casual,
	time_of_day,
	COUNT(*) AS total_rides,
	ROUND(AVG(trip_duration_minutes), 2) AS avg_trip_duration,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER 
	(PARTITION BY member_casual), 2) AS percentage
FROM public.cyclistic_analysis
GROUP BY member_casual,time_of_day;

-- Q5; How does bike usage differ
--between casual riders and annual members?

SELECT 
	member_casual,
	rideable_type,
	COUNT(*) AS total_rides,
	ROUND(AVG(trip_duration_minutes), 2) AS avg_trip_duration,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER 
	(PARTITION BY member_casual), 2) AS percentage
FROM public.cyclistic_analysis
GROUP BY member_casual,rideable_type;

-- Q5; Are casual riders more likely than annual 
--members to undertake round trips or one-way journeys?

SELECT 
	member_casual,
	trip_type,
	COUNT(*) AS total_rides,
	ROUND(AVG(trip_duration_minutes), 2) AS avg_trip_duration,
	ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER 
	(PARTITION BY member_casual), 2) AS percentage
FROM public.cyclistic_analysis
GROUP BY member_casual,trip_type;

-- Q5: Which stations experience the highest casual rider activity,
-- and where should Cyclistic prioritise physical membership advertising?

SELECT 
	member_casual,
	start_station_name,
	COUNT(*) AS total_rides,
	ROUND(AVG(trip_duration_minutes), 2) AS avg_trip_duration
FROM public.cyclistic_analysis
WHERE start_station_name != 'undetermined'
	AND member_casual = 'casual'
GROUP BY member_casual,start_station_name
ORDER BY total_rides DESC
LIMIT 10;

SELECT 
	member_casual,
	end_station_name,
	COUNT(*) AS total_rides,
	ROUND(AVG(trip_duration_minutes), 2) AS avg_trip_duration
FROM public.cyclistic_analysis
WHERE end_station_name != 'undetermined'
	AND member_casual = 'casual'
GROUP BY member_casual,end_station_name
ORDER BY total_rides DESC
LIMIT 10;
