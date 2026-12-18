# 02-summaries.R  |  IIS 2026/27  |  Session 2, worksheet 2
#
# Summarise the clean tables by group, make a descriptive table of the
# patients and a plot of systolic blood pressure over the visits.
# This script reads data/processed/. Run scripts/01-import-clean.R first.

# 1. Packages ----
library(tidyverse)
library(here)
library(gtsummary)  # descriptive tables

# 2. Import the clean tables ----
# These are normal CSV files. read_csv() reads the dates as dates.
patients <- read_csv(here("data", "processed", "patients.csv"))
visits <- read_csv(here("data", "processed", "visits.csv"))

# 3. Join visits to patients ----
# Each visit gets the columns of its patient. Then calculate the age at the visit.
visits_full <- visits |>
  left_join(patients, by = "patient_id") |>
  mutate(age = year(visit_date) - birth_year)

glimpse(visits_full)

# 4. Summaries by group ----
# By sex.
visits_full |>
  group_by(sex) |>
  summarise(
    patients = n_distinct(patient_id),
    visits = n(),
    mean_sbp = mean(systolic_bp, na.rm = TRUE),
    mean_dbp = mean(diastolic_bp, na.rm = TRUE)
  )

# By ICD-10 code.
visits_full |>
  group_by(icd10_code) |>
  summarise(
    patients = n_distinct(patient_id),
    visits = n(),
    mean_sbp = mean(systolic_bp, na.rm = TRUE),
    mean_dbp = mean(diastolic_bp, na.rm = TRUE)
  )

# 5. Blood pressure at the last visit ----
# Controlled: systolic below 140 mmHg and diastolic below 90 mmHg.
last_visit <- visits_full |>
  filter(!is.na(visit_date)) |>
  group_by(patient_id) |>
  slice_max(visit_date, n = 1, with_ties = FALSE) |>
  ungroup() |>
  mutate(controlled = systolic_bp < 140 & diastolic_bp < 90)

count(last_visit, controlled)

last_visit |>
  group_by(sex) |>
  summarise(
    patients = n(),
    controlled_pct = 100 * mean(controlled, na.rm = TRUE)
  )

# 6. Descriptive table of the patients ----
# One row per patient: age at the first visit, number of visits and BP control
# at the last visit.
first_visit <- visits_full |>
  filter(!is.na(visit_date)) |>
  group_by(patient_id) |>
  slice_min(visit_date, n = 1, with_ties = FALSE) |>
  ungroup() |>
  select(patient_id, age_first_visit = age)

patient_table <- patients |>
  left_join(first_visit, by = "patient_id") |>
  left_join(count(visits, patient_id, name = "n_visits"), by = "patient_id") |>
  left_join(select(last_visit, patient_id, controlled), by = "patient_id")

table_patients <- patient_table |>
  select(sex, age_first_visit, icd10_code, n_visits, controlled) |>
  tbl_summary(
    by = sex,
    label = list(
      age_first_visit ~ "Age at the first visit, years",
      icd10_code ~ "Diagnosis, ICD-10",
      n_visits ~ "Number of visits",
      controlled ~ "BP controlled at the last visit"
    ),
    type = list(n_visits ~ "continuous"),
    missing_text = "Missing"
  )
table_patients

# 7. Plot: systolic blood pressure over the visits ----
bp_by_visit <- visits_full |>
  filter(!is.na(visit_date), !is.na(sex)) |>
  arrange(patient_id, visit_date) |>
  group_by(patient_id) |>
  mutate(visit_number = row_number()) |>
  ungroup() |>
  filter(visit_number <= 8) |>
  group_by(sex, visit_number) |>
  summarise(mean_sbp = mean(systolic_bp, na.rm = TRUE), .groups = "drop")

ggplot(bp_by_visit, aes(x = visit_number, y = mean_sbp, colour = sex)) +
  geom_line() +
  geom_point() +
  geom_hline(yintercept = 140, linetype = "dashed") +
  scale_x_continuous(breaks = 1:8) +
  labs(
    x = "Visit number",
    y = "Mean systolic BP (mmHg)",
    colour = "Sex"
  ) +
  theme_minimal()

ggsave(here("figures", "sbp-by-visit.png"), width = 6, height = 4, dpi = 150)
