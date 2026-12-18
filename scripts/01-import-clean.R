# 01-import-clean.R  |  IIS 2026/27  |  Session 2, worksheet 1
#
# Import the raw tables patients and visits, clean them with the data
# dictionary and save the clean tables in data/processed/.
# Run one line at a time: put the cursor on the line, press Ctrl/Cmd + Enter.
# Read the output in the Console before you go to the next line.

# 1. Packages ----
library(tidyverse)  # readr, dplyr, stringr, lubridate, ggplot2
library(here)       # file paths from the project folder
library(janitor)    # clean_names(), get_dupes()

# 2. The data dictionary ----
# The dictionary is a normal CSV: comma between columns, dot as decimal mark.
dictionary <- read_csv(here("data", "raw", "dictionary.csv"))
dictionary

# The limits of each numeric variable come from the column allowed_values.
# "80 to 240" becomes min = 80 and max = 240.
limits <- dictionary |>
  filter(type %in% c("integer", "decimal")) |>
  separate_wider_delim(allowed_values, delim = " to ", names = c("min", "max")) |>
  mutate(min = as.numeric(min), max = as.numeric(max)) |>
  select(variable, min, max)
limits

# keep_in_range() keeps a value that is inside the limits of its variable.
# It changes a value outside the limits to NA.
keep_in_range <- function(x, var) {
  lim <- filter(limits, variable == var)
  if_else(between(x, lim$min, lim$max), x, NA)
}

# 3. Patients: import ----
# A Portuguese Excel CSV: semicolon between columns, comma as decimal mark.
# read_csv2() reads this format in one step. read_delim() shows each choice.
patients_raw <- read_delim(
  here("data", "raw", "patients.csv"),
  delim = ";",
  locale = locale(decimal_mark = ",")
)

# 4. Patients: inspect ----
glimpse(patients_raw)
count(patients_raw, sex)
count(patients_raw, icpc2_code)
count(patients_raw, icd10_code)
summary(patients_raw$birth_year)
get_dupes(patients_raw)

# 5. Patients: clean ----
patients <- patients_raw |>
  # The names are already clean here. Names in other files often are not.
  clean_names() |>
  # Remove the rows that are exact copies of a row above.
  distinct() |>
  mutate(
    # Codes: remove all spaces (" K86", "K86 " and "K 86"), then use capitals.
    icpc2_code = str_to_upper(str_remove_all(icpc2_code, " ")),
    icd10_code = str_to_upper(str_remove_all(icd10_code, " ")),
    # Sex: the dictionary allows M and F only.
    # The dictionary says: in raw exports, 1 = male, 2 = female. Other values become NA.
    sex = str_to_lower(str_trim(sex)),
    sex = case_when(
      sex %in% c("m", "male", "1") ~ "M",
      sex %in% c("f", "female", "2") ~ "F"
    ),
    # Dates come in three formats: 20/07/2023, 2023-07-20 and 20-07-2023.
    diagnosis_date = as_date(parse_date_time(diagnosis_date, orders = c("dmy", "ymd"))),
    # Impossible values (10 times too large, or negative) become NA.
    birth_year = keep_in_range(birth_year, "birth_year")
  )

# 6. Patients: check ----
count(patients, sex)
count(patients, icpc2_code)
count(patients, icd10_code)
summary(patients)

# 7. Visits: import ----
visits_raw <- read_delim(
  here("data", "raw", "visits.csv"),
  delim = ";",
  locale = locale(decimal_mark = ",")
)

# 8. Visits: inspect ----
glimpse(visits_raw)
nrow(visits_raw)
summary(visits_raw)
get_dupes(visits_raw)

# 9. Visits: clean ----
visits <- visits_raw |>
  clean_names() |>
  distinct() |>
  mutate(
    visit_date = as_date(parse_date_time(visit_date, orders = c("dmy", "ymd"))),
    systolic_bp = keep_in_range(systolic_bp, "systolic_bp"),
    diastolic_bp = keep_in_range(diastolic_bp, "diastolic_bp"),
    heart_rate_bpm = keep_in_range(heart_rate_bpm, "heart_rate_bpm"),
    weight_kg = keep_in_range(weight_kg, "weight_kg")
  )

# 10. Visits: check ----
nrow(visits)
summary(visits)

# 11. Save the clean tables ----
# write_csv() writes a comma between columns, a dot as decimal mark and UTF-8.
# Dates are written as YYYY-MM-DD.
write_csv(patients, here("data", "processed", "patients.csv"), na = "")
write_csv(visits, here("data", "processed", "visits.csv"), na = "")
