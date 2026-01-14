SELECT location
FROM covid_deaths cd
WHERE continent != ''
GROUP BY location
ORDER BY location

-- Step 1 - Select Data that we are going to be using
SELECT location, date, total_cases, new_cases, total_deaths, population
FROM covid_deaths cd 
ORDER BY location, date

-- Looking at total cases vs total deaths
-- Show likelihood of dying if you contract covid in your country
SELECT 
	location, 
	date, 
	total_cases, 
	total_deaths, 
	total_deaths * 1.0 / NULLIF(total_cases, 0) * 100 AS death_percentage
FROM covid_deaths cd 
WHERE 
	location ~* 'states'
	AND continent != ''
ORDER BY location, date

-- Looking at total cases vs population
SELECT 
	location, 
	date, 
	total_cases, 
	population, 
	total_cases * 1.0 / population * 100 AS cases_percentage
FROM covid_deaths cd 
WHERE 
	location ~* 'states'    
	AND continent != ''
ORDER BY location, date

-- Looking at countries with highest infection rate compared to population
-- Looking at total cases vs population
SELECT 
	continent,
	location,
	population, 
	MAX(total_cases) AS highest_infection_count, 
	MAX(total_cases) * 1.0 / population * 100 AS percent_infected
FROM covid_deaths cd
WHERE location ~* 'canada'
GROUP BY continent, location, population
ORDER BY percent_infected DESC


-- Showing countries with Highest Death Count per population
SELECT 
	location, 
	population, 
	MAX(total_deaths) AS total_death_count, 
	MAX(total_deaths) * 1.0 / population * 100 AS percent_dead
FROM covid_deaths cd
WHERE continent != '' --AND LOCATION ~* 'canada'
GROUP BY location, population
ORDER BY total_death_count DESC

-- Lets break things down by continent. 
SELECT 
	location,
	MAX(total_deaths)
FROM covid_deaths cd
WHERE continent = ''
GROUP BY location

--Extracting total deaths by continent
--MJ update. I've added this query so that i understand how to summarise total deaths by continent without having the convenient '' continent rows.
SELECT 
	continent,
	sum(highest_total_deaths) AS total_deaths_by_continent
FROM (
	SELECT DISTINCT ON (location)  --SELECT DISTINCT ON returns one row from location. It will be the first row, which is why we have ordered total deaths in desc order as we want the highest deaths
		continent,
		location,
		total_deaths AS highest_total_deaths
	FROM covid_deaths
	WHERE 
		continent != '' 
		AND total_deaths IS NOT NULL
	ORDER BY LOCATION, total_deaths DESC
) 
GROUP BY continent
ORDER BY total_deaths_by_continent


-- GLOBAL NUMBERS
SELECT  
	date,
	SUM(new_cases) AS total_new_cases,
	SUM(new_deaths) AS total_new_deaths,
	sum(new_deaths) / NULLIF(sum(new_cases),0) * 100 AS death_percentage
FROM covid_deaths cd 
WHERE continent != ''
GROUP BY date
ORDER BY date


-- Looking at total population vs vaccinations
SELECT
	cd.continent,
	cd.location,
	cd.date,
	cd.population,
	cv.new_vaccinations,
	SUM(cv.new_vaccinations) OVER 
		(PARTITION BY cd.location ORDER BY cd.date) AS rolling_vaccinations
FROM covid_deaths cd
JOIN covid_vaccinations cv 
	ON cd.location = cv.location 
	AND cd.date = cv.date
WHERE cd.continent != ''
	AND cd.LOCATION = 'Albania'
ORDER BY location, date

-- Using CTE (common table expression)
-- To create the new column using rolling_vaccinations
WITH pop_vs_vac AS (
	SELECT
		cd.continent,
		cd.location,
		cd.date,
		cd.population,
		cv.new_vaccinations,
		SUM(cv.new_vaccinations) OVER 
			(PARTITION BY cd.location ORDER BY cd.date) AS rolling_vaccinations	
	FROM covid_deaths cd
	JOIN covid_vaccinations cv 
		ON cd.location = cv.location 
		AND cd.date = cv.date
	WHERE cd.continent != ''
		AND cd.LOCATION = 'Albania'
	ORDER BY location, date
)
SELECT 
	*,
	rolling_vaccinations * 1.0 / population * 100 AS rate	
FROM pop_vs_vac


--Using temp table for same as above
DROP TABLE IF EXISTS percent_population_vaccinated;

CREATE TABLE percent_population_vaccinated(
	continent VARCHAR(255),
	location VARCHAR(255),
	date DATE,
	population NUMERIC,
	new_vaccinations NUMERIC,
	rolling_vaccinations NUMERIC
	);

INSERT INTO percent_population_vaccinated  (
	continent,
	location,
	date,
	population,
	new_vaccinations,
	rolling_vaccinations
)
	SELECT
		cd.continent,
		cd.location,
		cd.date,
		cd.population,
		cv.new_vaccinations,
		SUM(cv.new_vaccinations) OVER 
			(PARTITION BY cd.location ORDER BY cd.date) AS rolling_vaccinations	
	FROM covid_deaths cd
	JOIN covid_vaccinations cv 
		ON cd.location = cv.location 
		AND cd.date = cv.date
	WHERE cd.continent != ''
		AND cd.LOCATION = 'Albania'
	ORDER BY location, date;

SELECT 
	*,
	rolling_vaccinations * 1.0 / population * 100 AS rate
FROM percent_population_vaccinated


-- Creating view to store data for later visualisations
CREATE VIEW percent_population_vaccinated AS
	SELECT
		cd.continent,
		cd.location,
		cd.date,
		cd.population,
		cv.new_vaccinations,
		SUM(cv.new_vaccinations) OVER 
			(PARTITION BY cd.location ORDER BY cd.date) AS rolling_vaccinations	
	FROM covid_deaths cd
	JOIN covid_vaccinations cv 
		ON cd.location = cv.location 
		AND cd.date = cv.date
	WHERE cd.continent != ''
		AND cd.LOCATION = 'Albania'
	ORDER BY location, date;


SELECT *
FROM percent_population_vaccinated ppv 



