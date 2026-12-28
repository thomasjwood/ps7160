# UNDPOLAR data_full_V12

#Update Hungary Immigration Data

library(tidyverse)
library(sjmisc)
library(sjlabelled)
library(psych)
library(labelled)
library(rio)

# -------------------------------------------------------------------#
#### 1. File: .RData ####
# -------------------------------------------------------------------#

#UPDATE August 21, 2026
#Immigration: Hungary Exception - indicates actual perception
und_v10 <- und_v10%>%
  mutate(immigration_actual_right = case_when(Country == 5 ~ immigration_right,   
                                              Country != 5 ~ NA),
         immigration_actual_left = case_when(Country == 5 ~ immigration_left,   
                                             Country != 5 ~ NA),
         immigration_right = case_when(Country == 5 ~ NA,   
                                       Country != 5 ~ immigration_right),
         immigration_left = case_when(Country == 5 ~ NA,   
                                      Country != 5 ~ immigration_left)
  )


# saving the data
save(und_v10, file = "UNDPOLAR data_full_12.RData")

# -------------------------------------------------------------------#
#### 2. File: .dta ####
# -------------------------------------------------------------------#

#UPDATE August 21, 2026
#Immigration: Hungary Exception - indicates actual perception
data_dta <- data_dta%>%
  mutate(immigration_actual_right = case_when(Country == 5 ~ immigration_right,   
                                              Country != 5 ~ NA),
         immigration_actual_left = case_when(Country == 5 ~ immigration_left,   
                                             Country != 5 ~ NA),
         immigration_right = case_when(Country == 5 ~ NA,   
                                       Country != 5 ~ immigration_right),
         immigration_left = case_when(Country == 5 ~ NA,   
                                      Country != 5 ~ immigration_left)
  )

rio::export(data_dta, file = "UNDPOLAR data_full_V12.dta", format = "stata")

# -------------------------------------------------------------------#
#### 3. File: .sav ####
# -------------------------------------------------------------------#

data_sav <- rio::import("UNDPOLAR data_full_V11.sav")

#UPDATE August 21, 2026
#Immigration: Hungary Exception - indicates actual perception
data_sav <- data_sav%>%
  mutate(immigration_actual_right = case_when(Country == 5 ~ immigration_right,   
                                              Country != 5 ~ NA),
         immigration_actual_left = case_when(Country == 5 ~ immigration_left,   
                                             Country != 5 ~ NA),
         immigration_right = case_when(Country == 5 ~ NA,   
                                       Country != 5 ~ immigration_right),
         immigration_left = case_when(Country == 5 ~ NA,   
                                      Country != 5 ~ immigration_left)
  )

rio::export(data_sav, file = "UNDPOLAR data_full_V12.sav", format = "spss")
