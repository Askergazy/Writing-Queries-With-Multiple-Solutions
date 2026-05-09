-- =========================================================
-- 1. Which staff members made the highest revenue
--    for each store in 2017?
-- =========================================================

-- Solution 1: GROUP BY + CTE + MAX

WITH staff_revenue AS (
    SELECT
        s.store_id,
        st.staff_id,
        st.first_name,
        st.last_name,
        SUM(p.amount) AS total_revenue
    FROM payment p
    JOIN staff st
        ON p.staff_id = st.staff_id
    JOIN store s
        ON st.store_id = s.store_id
    WHERE EXTRACT(YEAR FROM p.payment_date) = 2017
    GROUP BY s.store_id, st.staff_id, st.first_name, st.last_name
),
max_revenue AS (
    SELECT
        store_id,
        MAX(total_revenue) AS max_total
    FROM staff_revenue
    GROUP BY store_id
)
SELECT
    sr.store_id,
    sr.staff_id,
    sr.first_name,
    sr.last_name,
    sr.total_revenue
FROM staff_revenue sr
JOIN max_revenue mr
    ON sr.store_id = mr.store_id
   AND sr.total_revenue = mr.max_total
ORDER BY sr.store_id;


-- Solution 2: Window Function

SELECT
    store_id,
    staff_id,
    first_name,
    last_name,
    total_revenue
FROM (
    SELECT
        st.store_id,
        st.staff_id,
        st.first_name,
        st.last_name,
        SUM(p.amount) AS total_revenue,
        RANK() OVER (
            PARTITION BY st.store_id
            ORDER BY SUM(p.amount) DESC
        ) AS revenue_rank
    FROM payment p
    JOIN staff st
        ON p.staff_id = st.staff_id
    WHERE EXTRACT(YEAR FROM p.payment_date) = 2017
    GROUP BY
        st.store_id,
        st.staff_id,
        st.first_name,
        st.last_name
) t
WHERE revenue_rank = 1
ORDER BY store_id;


-- =========================================================
-- 2. Which five movies were rented more than the others,
--    and what is the expected age of the audience?
-- =========================================================

-- Solution 1: ORDER BY + LIMIT

SELECT
    f.film_id,
    f.title,
    f.rating,
    COUNT(r.rental_id) AS rental_count
FROM film f
JOIN inventory i
    ON f.film_id = i.film_id
JOIN rental r
    ON i.inventory_id = r.inventory_id
GROUP BY
    f.film_id,
    f.title,
    f.rating
ORDER BY rental_count DESC
LIMIT 5;


-- Solution 2: Window Function DENSE_RANK

WITH movie_rentals AS (
    SELECT
        f.film_id,
        f.title,
        f.rating,
        COUNT(r.rental_id) AS rental_count,
        DENSE_RANK() OVER (
            ORDER BY COUNT(r.rental_id) DESC
        ) AS rental_rank
    FROM film f
    JOIN inventory i
        ON f.film_id = i.film_id
    JOIN rental r
        ON i.inventory_id = r.inventory_id
    GROUP BY
        f.film_id,
        f.title,
        f.rating
)
SELECT
    film_id,
    title,
    rating,
    rental_count
FROM movie_rentals
WHERE rental_rank <= 5
ORDER BY rental_count DESC;


-- =========================================================
-- 3. Which actors/actresses didn't act for a longer
--    period of time than the others?
-- =========================================================

-- Assumption:
-- We determine inactivity period using the latest film release year.
-- Actors whose latest movie is the oldest are considered inactive longest.


-- Solution 1: MIN of latest release year

WITH actor_last_film AS (
    SELECT
        a.actor_id,
        a.first_name,
        a.last_name,
        MAX(f.release_year) AS last_film_year
    FROM actor a
    JOIN film_actor fa
        ON a.actor_id = fa.actor_id
    JOIN film f
        ON fa.film_id = f.film_id
    GROUP BY
        a.actor_id,
        a.first_name,
        a.last_name
)
SELECT
    actor_id,
    first_name,
    last_name,
    last_film_year
FROM actor_last_film
WHERE last_film_year = (
    SELECT MIN(last_film_year)
    FROM actor_last_film
);


-- Solution 2: Window Function

SELECT
    actor_id,
    first_name,
    last_name,
    last_film_year
FROM (
    SELECT
        a.actor_id,
        a.first_name,
        a.last_name,
        MAX(f.release_year) AS last_film_year,
        RANK() OVER (
            ORDER BY MAX(f.release_year)
        ) AS inactivity_rank
    FROM actor a
    JOIN film_actor fa
        ON a.actor_id = fa.actor_id
    JOIN film f
        ON fa.film_id = f.film_id
    GROUP BY
        a.actor_id,
        a.first_name,
        a.last_name
) t
WHERE inactivity_rank = 1;


-- =========================================================
-- Clarification Notes
-- =========================================================

-- 1. "Highest revenue" interpreted as:
--    total payment amount processed by staff in 2017.

-- 2. "Expected age of audience" interpreted as:
--    MPAA rating from the film.rating column
--    (G, PG, PG-13, R, NC-17).

-- 3. "Didn't act for a longer period of time" interpreted as:
--    actors whose newest released film is older than others.