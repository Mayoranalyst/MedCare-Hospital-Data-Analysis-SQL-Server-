
CREATE Database MedCare
USE MedCare

SELECT *FROM Hospital
SELECT *FROM Patient

SELECT COUNT(*) AS patient_rows FROM Patient;
SELECT COUNT(*) AS visit_rows   FROM Hospital;

EXEC sp_help 'Patient';
EXEC sp_help 'Hospital';
-- Data Cleaning--

ALTER TABLE Patient ALTER COLUMN Patient_ID VARCHAR(10) NOT NULL;
ALTER TABLE Patient ALTER COLUMN Date_of_Birth DATE;
ALTER TABLE Hospital ALTER COLUMN Visit_ID VARCHAR(10) NOT NULL;
ALTER TABLE Hospital ALTER COLUMN Patient_ID VARCHAR(10) NOT NULL;
ALTER TABLE Hospital ALTER COLUMN Visit_Date DATE;

ALTER TABLE Patient
    ADD CONSTRAINT PK_Patients PRIMARY KEY (Patient_ID);

ALTER TABLE Hospital
    ADD CONSTRAINT PK_Hospital PRIMARY KEY (Visit_ID);

ALTER TABLE Hospital
    ADD CONSTRAINT FK_Visits_Patients
    FOREIGN KEY (Patient_ID) REFERENCES Patient (Patient_ID);
-- checking for duplicate records--
    SELECT Patient_ID, COUNT(*) AS times_listed
FROM Patient
GROUP BY Patient_ID
HAVING COUNT(*) > 1;

SELECT Visit_ID, COUNT(*) AS times_listed
FROM Hospital
GROUP BY Visit_ID
HAVING COUNT(*) > 1;

-- check missing values--
SELECT *
FROM Hospital
WHERE Visit_ID IS NULL
   OR Patient_ID IS NULL
   OR Visit_Date IS NULL
   OR Department IS NULL
   OR Diagnosis IS NULL
   OR Visit_Type IS NULL
   OR Treatment_Cost_NGN IS NULL
   OR Visit_Status IS NULL;

   SELECT *
FROM Patient
WHERE Patient_ID IS NULL
   OR First_Name IS NULL
   OR Last_Name IS NULL
   OR Gender IS NULL
   OR Date_of_Birth IS NULL
   OR City IS NULL
   OR Blood_Group IS NULL
   OR Insurance_Type IS NULL;

   -- checking for errors--

SELECT DISTINCT City, LEN(City) AS city_length
FROM Patient
WHERE City <> TRIM(City);

SELECT City, COUNT(*) AS patients
FROM Patient
GROUP BY City
ORDER BY City;

SELECT Department, COUNT(*) AS visits
FROM Hospital
GROUP BY Department
ORDER BY Department;

UPDATE Patient
SET City           = UPPER(LEFT(TRIM(City), 1)) + LOWER(SUBSTRING(TRIM(City), 2, LEN(City))),
    Insurance_Type = TRIM(Insurance_Type);


   SELECT COUNT(*) AS bad_costs
FROM Hospital
WHERE Treatment_Cost_NGN <= 0 OR Treatment_Cost_NGN IS NULL;


SELECT v.Visit_ID
FROM Hospital AS v
LEFT JOIN Patient AS p ON v.Patient_ID = p.Patient_ID
WHERE p.Patient_ID IS NULL;

--Registered patients (aggregate)--

SELECT COUNT(DISTINCT Patient_ID) AS total_patients
FROM Patient;

--Total hospital visits (aggregate)--
SELECT COUNT(Visit_ID) AS total_visits
FROM Hospital;

/*Visits per department, busiest first (GROUP BY, ORDER BY)
 The top row is the highest, the bottom row is the lowest*/

SELECT Department, COUNT(*) AS total_visits
FROM Hospital
GROUP BY Department
ORDER BY total_visits DESC;


SELECT TOP 1 Department, COUNT(*) AS total_visits
FROM Hospital
GROUP BY Department
ORDER BY total_visits DESC;

SELECT TOP 1 Department, COUNT(*) AS total_visits
FROM Hospital
GROUP BY Department
ORDER BY total_visits ASC;

--Cities by registered patients --

SELECT City, COUNT(*) AS total_patients
FROM Patient
GROUP BY City
ORDER BY total_patients DESC;

 --Patients who visited more than once --
SELECT COUNT(*) AS repeat_patients
FROM (
    SELECT Patient_ID
    FROM Hospital
    GROUP BY Patient_ID
    HAVING COUNT(*) > 1
) AS repeat_visitors;

--Visit type distribution with percentage --
SELECT
    Visit_Type,
    COUNT(*) AS total_visits,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS pct_of_visits
FROM Hospital
GROUP BY Visit_Type
ORDER BY total_visits DESC;

--month with highest number of visits --
SELECT TOP 1
    MONTH(Visit_Date)AS month_number,
    DATENAME(MONTH, Visit_Date) AS month_name,
    COUNT(*) AS total_visits
FROM Hospital
GROUP BY MONTH(Visit_Date), DATENAME(MONTH, Visit_Date)
ORDER BY total_visits DESC;

--B. Treatment Cost Analysis--

--Total treatment cost--

SELECT SUM(Treatment_Cost_NGN) AS total_cost_ngn
FROM Hospital;

--Average cost per visit --

SELECT AVG(Treatment_Cost_NGN * 1.0) AS avg_cost_per_visit
FROM Hospital;


--Total and average cost per department--
SELECT
    Department,
    SUM(Treatment_Cost_NGN) AS total_cost,
    AVG(Treatment_Cost_NGN * 1.0) AS avg_cost,
    COUNT(*) AS visits
FROM Hospital
GROUP BY Department
ORDER BY total_cost DESC; 

--Five most expensive diagnoses by average cost --
SELECT TOP 5
    Diagnosis,
    AVG(Treatment_Cost_NGN * 1.0) AS avg_cost,
    COUNT(*) AS cases
FROM Hospital
GROUP BY Diagnosis
ORDER BY avg_cost DESC;

--Patients with the highest accumulated cost--
SELECT TOP 10
    p.Patient_ID,
    p.First_Name,
    p.Last_Name,
    COUNT(v.Visit_ID) AS visits,
    SUM(v.Treatment_Cost_NGN) AS total_cost
FROM Patient AS p
INNER JOIN Hospital AS v ON p.Patient_ID = v.Patient_ID
GROUP BY p.Patient_ID, p.First_Name, p.Last_Name
ORDER BY total_cost DESC;


--Cost by visit type --
SELECT
    Visit_Type,
    COUNT(*) AS visits,
    SUM(Treatment_Cost_NGN)         AS total_cost,
    AVG(Treatment_Cost_NGN * 1.0)   AS avg_cost
FROM Hospital
GROUP BY Visit_Type
ORDER BY avg_cost DESC;

--Month with the highest total cost --
SELECT TOP 1
    YEAR(Visit_Date)         AS visit_year,
    MONTH(Visit_Date)        AS visit_month,
    SUM(Treatment_Cost_NGN)  AS total_cost
FROM Hospital
GROUP BY YEAR(Visit_Date), MONTH(Visit_Date)
ORDER BY total_cost DESC;

--Section C, Patient Demographics Analysis--

--Patients by gender --
/*SELECT
    Gender,
    COUNT(*) AS total_patients,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS pct
FROM Patient
GROUP BY Gender;

/*Average age of registered patients */
SELECT AVG(
    DATEDIFF(YEAR, Date_of_Birth, GETDATE())
    - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, Date_of_Birth, GETDATE()), Date_of_Birth) > GETDATE()
           THEN 1 ELSE 0 END * 1.0
) AS avg_age
FROM Patient;

--Patients by age group --
WITH patient_age AS (
    SELECT
        Patient_ID,
        Gender,
        DATEDIFF(YEAR, Date_of_Birth, GETDATE())
          - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, Date_of_Birth, GETDATE()), Date_of_Birth) > GETDATE()
                 THEN 1 ELSE 0 END AS age
    FROM Patient
),
age_band AS (
    SELECT
        Patient_ID,
        Gender,
        CASE
            WHEN age < 18 THEN '0-17'
            WHEN age BETWEEN 18 AND 35 THEN '18-35'
            WHEN age BETWEEN 36 AND 50 THEN '36-50'
            WHEN age BETWEEN 51 AND 65 THEN '51-65'
            ELSE '66+'
        END AS age_group
    FROM patient_age
)
SELECT age_group, COUNT(*) AS total_patients
FROM age_band
GROUP BY age_group
ORDER BY total_patients DESC;

--Five most common blood groups --
SELECT TOP 5 Blood_Group, COUNT(*) AS total_patients
FROM Patient
GROUP BY Blood_Group
ORDER BY total_patients DESC;


--Cities with the most patients--

SELECT
    p.City,
    COUNT(DISTINCT p.Patient_ID) AS patients,
    COUNT(v.Visit_ID)            AS visits
FROM Patient AS p
LEFT JOIN Hospital AS v ON p.Patient_ID = v.Patient_ID
GROUP BY p.City
ORDER BY patients DESC;


--Visit frequency by gender --


SELECT
    p.Gender,
    COUNT(DISTINCT p.Patient_ID) AS patients,
    COUNT(v.Visit_ID) AS visits,
    CAST(1.0 * COUNT(v.Visit_ID) / COUNT(DISTINCT p.Patient_ID)
         AS DECIMAL(5,3))                                          AS visits_per_patient
FROM Patient AS p
LEFT JOIN Hospital AS v ON p.Patient_ID = v.Patient_ID
GROUP BY p.Gender;

--Age group with the highest total treatment cost--
WITH patient_age AS (
    SELECT
        Patient_ID,
        DATEDIFF(YEAR, Date_of_Birth, GETDATE())
          - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, Date_of_Birth, GETDATE()), Date_of_Birth) > GETDATE()
                 THEN 1 ELSE 0 END AS age
    FROM Patient
)
SELECT
    CASE
        WHEN a.age < 18 THEN '0-17'
        WHEN a.age BETWEEN 18 AND 35 THEN '18-35'
        WHEN a.age BETWEEN 36 AND 50 THEN '36-50'
        WHEN a.age BETWEEN 51 AND 65 THEN '51-65'
        ELSE '66+'
    END AS age_group,
    SUM(v.Treatment_Cost_NGN) AS total_cost
FROM patient_age AS a
INNER JOIN Hospital AS v ON a.Patient_ID = v.Patient_ID
GROUP BY
    CASE
        WHEN a.age < 18 THEN '0-17'
        WHEN a.age BETWEEN 18 AND 35 THEN '18-35'
        WHEN a.age BETWEEN 36 AND 50 THEN '36-50'
        WHEN a.age BETWEEN 51 AND 65 THEN '51-65'
        ELSE '66+'
    END
ORDER BY total_cost DESC;*/

--Section D, Diagnosis and Medical Conditions--

--Ten most frequent diagnoses --

SELECT TOP 10 Diagnosis, COUNT(*) AS cases
FROM Hospital
GROUP BY Diagnosis
ORDER BY cases DESC;

--Diagnosis with the highest total cost --
SELECT TOP 1 Diagnosis, SUM(Treatment_Cost_NGN) AS total_cost, COUNT(*) AS cases
FROM Hospital
GROUP BY Diagnosis
ORDER BY total_cost DESC;

--Department treating the greatest variety of diagnoses --
SELECT
    Department,
    COUNT(DISTINCT Diagnosis) AS distinct_diagnoses
FROM Hospital
GROUP BY Department
ORDER BY distinct_diagnoses DESC;

--Most common diagnoses by gender --
/*WITH gender_diagnosis AS (
    SELECT
        p.Gender,
        v.Diagnosis,
        COUNT(*) AS cases
    FROM Hospital AS v
    INNER JOIN Patient AS p ON v.Patient_ID = p.Patient_ID
    GROUP BY p.Gender, v.Diagnosis
),
ranked AS (
    SELECT
        Gender,
        Diagnosis,
        cases,
        RANK() OVER (PARTITION BY Gender ORDER BY cases DESC) AS rnk
    FROM gender_diagnosis
)
SELECT Gender, rnk, Diagnosis, cases
FROM ranked
WHERE rnk <= 5
ORDER BY Gender, rnk;

--Diagnoses with the highest average cost--

SELECT TOP 5
    Diagnosis,
    AVG(Treatment_Cost_NGN * 1.0) AS avg_cost,
    COUNT(*)                      AS cases
FROM Hospital
GROUP BY Diagnosis
HAVING COUNT(*) >= 30
ORDER BY avg_cost DESC;

--Top diagnosis within each age group --
WITH visit_age AS (
    SELECT
        v.Diagnosis,
        DATEDIFF(YEAR, p.Date_of_Birth, GETDATE())
          - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, p.Date_of_Birth, GETDATE()), p.Date_of_Birth) > GETDATE()
                 THEN 1 ELSE 0 END AS age
    FROM Hospital AS v
    INNER JOIN Patient AS p ON v.Patient_ID = p.Patient_ID
),
banded AS (
    SELECT
        Diagnosis,
        CASE
            WHEN age < 18 THEN '0-17'
            WHEN age BETWEEN 18 AND 35 THEN '18-35'
            WHEN age BETWEEN 36 AND 50 THEN '36-50'
            WHEN age BETWEEN 51 AND 65 THEN '51-65'
            ELSE '66+'
        END AS age_group
    FROM visit_age
),
counted AS (
    SELECT age_group, Diagnosis, COUNT(*) AS cases
    FROM banded
    GROUP BY age_group, Diagnosis
)
SELECT age_group, Diagnosis, cases
FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY age_group ORDER BY cases DESC) AS rn
    FROM counted
) AS x
WHERE rn <= 3
ORDER BY age_group, rn;*/

--Insurance Analysis--

--Patients per insurance category --
SELECT
    Insurance_Type,
    COUNT(*) AS total_patients,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS pct_of_patients
FROM Patient
GROUP BY Insurance_Type
ORDER BY total_patients DESC;      -- top row answers E2

--Visits, cost and frequency per insurance category --
SELECT
    p.Insurance_Type,
    COUNT(DISTINCT p.Patient_ID) AS patients,
    COUNT(v.Visit_ID) AS visits,
    SUM(v.Treatment_Cost_NGN) AS total_cost,
    CAST(AVG(v.Treatment_Cost_NGN * 1.0) AS DECIMAL(10,2)) AS avg_cost_per_visit,
    CAST(1.0 * COUNT(v.Visit_ID) / COUNT(DISTINCT p.Patient_ID)
         AS DECIMAL(5,3)) AS visits_per_patient
FROM Patient AS p
LEFT JOIN Hospital AS v ON p.Patient_ID = v.Patient_ID
GROUP BY p.Insurance_Type
ORDER BY total_cost DESC;

-- Departments with the highest cost for insured patients--
SELECT
    v.Department,
    SUM(v.Treatment_Cost_NGN) AS insured_cost
FROM Hospital AS v
INNER JOIN Patient AS p ON v.Patient_ID = p.Patient_ID
WHERE p.Insurance_Type IN ('NHIA', 'Private Insurance')
GROUP BY v.Department
ORDER BY insured_cost DESC;

--E6 extension: insured share of each department's total cost --
SELECT
    Department,
    SUM(CASE WHEN Insurance_Type <> 'Self-Pay' THEN Treatment_Cost_NGN ELSE 0 END) AS insured_cost,
    SUM(Treatment_Cost_NGN) AS total_cost,
    CAST(100.0 * SUM(CASE WHEN Insurance_Type <> 'Self-Pay' THEN Treatment_Cost_NGN ELSE 0 END)
         / SUM(Treatment_Cost_NGN) AS DECIMAL(5,2)) AS pct_insured
FROM (
    SELECT v.Department, v.Treatment_Cost_NGN, p.Insurance_Type
    FROM Hospital AS v
    INNER JOIN Patient AS p ON v.Patient_ID = p.Patient_ID
) AS visit_detail
GROUP BY Department
ORDER BY pct_insured DESC;

--F Hospital Visit Performance--

--Share of visits by status --
SELECT
    Visit_Status,
    COUNT(*) AS visits,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS pct_of_visits
FROM Hospital
GROUP BY Visit_Status
ORDER BY visits DESC;

-- F2. Departments with the most admitted patients
SELECT Department, COUNT(*) AS admitted_visits
FROM Hospital
WHERE Visit_Status = 'Admitted'
GROUP BY Department
ORDER BY admitted_visits DESC;

-- F3. Departments with the most discharged patients
SELECT Department, COUNT(*) AS discharged_visits
FROM Hospital
WHERE Visit_Status = 'Discharged'
GROUP BY Department
ORDER BY discharged_visits DESC;

-- F4. Visit status across departments, side by side --
SELECT
    Department,
    COUNT(*) AS total_visits,
    SUM(CASE WHEN Visit_Status = 'Admitted'           THEN 1 ELSE 0 END) AS admitted,
    SUM(CASE WHEN Visit_Status = 'Discharged'         THEN 1 ELSE 0 END) AS discharged,
    SUM(CASE WHEN Visit_Status = 'Follow-up Required' THEN 1 ELSE 0 END) AS follow_up_required,
    SUM(CASE WHEN Visit_Status = 'Referred'           THEN 1 ELSE 0 END) AS referred,
    CAST(100.0 * SUM(CASE WHEN Visit_Status = 'Admitted' THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5,1)) AS pct_admitted
FROM Hospital
GROUP BY Department
ORDER BY pct_admitted DESC;

-- F5. Monthly visit trend with month-over-month change --
WITH monthly AS (
    SELECT
        YEAR(Visit_Date)  AS visit_year,
        MONTH(Visit_Date) AS visit_month,
        COUNT(*)          AS visits
    FROM Hospital
    GROUP BY YEAR(Visit_Date), MONTH(Visit_Date)
)
SELECT
    visit_year,
    visit_month,
    visits,
    LAG(visits) OVER (ORDER BY visit_year, visit_month)          AS prev_month,
    visits - LAG(visits) OVER (ORDER BY visit_year, visit_month) AS change_vs_prev
FROM monthly
ORDER BY visit_year, visit_month;

-- F6. Visit type with the highest average cost.
SELECT Visit_Type, CAST(AVG(Treatment_Cost_NGN * 1.0) AS DECIMAL(10,2)) AS avg_cost
FROM Hospital
GROUP BY Visit_Type
ORDER BY avg_cost DESC;

--KPI query--

SELECT
    (SELECT COUNT(DISTINCT Patient_ID) FROM Patient) AS total_registered_patients,
    COUNT(v.Visit_ID) AS total_hospital_visits,
    SUM(v.Treatment_Cost_NGN) AS total_treatment_cost,
    CAST(AVG(v.Treatment_Cost_NGN * 1.0) AS DECIMAL(10,2)) AS average_treatment_cost
FROM Hospital AS v;


/*CREATE VIEW Patient_age AS
SELECT *,
    DATEDIFF(YEAR, Date_of_Birth, GETDATE())
      - CASE WHEN DATEADD(YEAR, DATEDIFF(YEAR, Date_of_Birth, GETDATE()), Date_of_Birth) > GETDATE()
             THEN 1 ELSE 0 END AS Age,
    CASE
      WHEN DATEDIFF(YEAR, Date_of_Birth, GETDATE()) < 30 THEN 'Under 30'
      WHEN DATEDIFF(YEAR, Date_of_Birth, GETDATE()) < 40 THEN '30-39'
      WHEN DATEDIFF(YEAR, Date_of_Birth, GETDATE()) < 50 THEN '40-49'
      WHEN DATEDIFF(YEAR, Date_of_Birth, GETDATE()) < 60 THEN '50-59'
      ELSE '60+'
    END AS Age_Group
FROM Patient;

SELECT *FROM Hospital
SELECT *FROM Patient*/