# [Water Access, Economic Growth, and Colonization, 2026] Coding Sample 

## Overview
This Do-file contains the Stata code and documentation used to conduct statistical analysis of Global Water Access levels [total, urban, and rural] and GDP per capita growth rate associations in the context of colonization.


## Software & Package Requirements
ssc install ftools
ssc install reghdfe

## How to Reproduce Results [Tables in Paper]
1. Open the Stata do-file [name]
2. Copy and paste the do-file information into the stata do-file
3. Run the code for the specific section

## Data Sources
Data obtained from AQUASTAT, World Bank Open Data, and the Issue Correlates of War Project (ICOW), covering data from 195 countries from 1990-2015. Data cleaning occured in R. The following code is for statistical analysis that occured in Stata. For more information, read section 3 in the writing sample. 

#1 Generate sample sizes to observe associations in country-year pairings where figures in all variables are present

* marks original regression sample with 4610 observations and 187 countries
gen common = !missing(T_PADW, R_PADW, U_PASDW, GDP_PC_Growth, Log_T_Pop, urban_percent)


*Table 2: Descriptive Statistics of key variables 
sum T_PADW R_PADW U_PASDW GDP_PC_Growth Log_T_Pop urban_percent if common==1

*Table 3: Descriptive Statistics for primary colonizer variable
preserve
keep if common==1
bysort iso3: keep if _n==1
contract ICOW_Colonizer, freq(Countries)
gsort -Countries ICOW_Colonizer
egen Total = total(Countries)
local tot = Total[1]
gen Percent = round(100*Countries/Total, 0.1)
drop Total
set obs `=_N+1'
replace ICOW_Colonizer = "Total" in l
replace Countries = `tot' in l
replace Percent = 100 in l
rename ICOW_Colonizer Colonizer
list, noobs sep(0)
export excel using Colonizer_Countss.xlsx, firstrow(variables) replace
restore

*Table 4: Descriptive Statistics by Primary Colonizer and outcome 
tabstat T_PADW R_PADW U_PASDW if inlist(ICOW_Colonizer, "United Kingdom", "France", "Spain") & common==1, by(ICOW_Colonizer) stats(n mean sd min max) nototal


*Table 5: Geospatal Associations Between Water Access and Economic Growth Variables 
*All models below have both country and year fixed effects 

*Column 1: Total Access of Improved Water Sources as the outcome variable
reghdfe T_PADW GDP_PC_Growth Log_T_Pop urban_percent if common==1, absorb(iso3 Year) vce(cluster iso3)

*Column 2: Rural Access of Improved Water Sources as the outcome variable
reghdfe R_PADW GDP_PC_Growth Log_T_Pop urban_percent if common==1, absorb(iso3 Year) vce(cluster iso3)

*Column 3: Urban Access of Improved Water Sources as the outcome variable
reghdfe U_PASDW GDP_PC_Growth Log_T_Pop urban_percent if common==1, absorb(iso3 Year) vce(cluster iso3)


*Table 6 (Total Access by Primary Colonizer)
*All models below have both country and year fixed effects 

*Column 1: Total Access to Improved Water Sources and Economic GDP Per Capita Growth Rate within the subssample of countries who were primarily colonized by the United Kingdom
reghdfe T_PADW GDP_PC_Growth Log_T_Pop urban_percent if common==1 & ICOW_Colonizer == "United Kingdom", absorb(iso3 Year) vce(cluster iso3)

*Column 2: Total Access to Improved Water Sources and Economic GDP Per Capita Growth Rate within the subssample of countries who were primarily colonized by France
reghdfe T_PADW GDP_PC_Growth Log_T_Pop urban_percent if common==1 & ICOW_Colonizer == "France", absorb(iso3 Year) vce(cluster iso3)

*Column 3: Total Access to Improved Water Sources and Economic GDP Per Capita Growth Rate within the subssample of countries who were primarily colonized by Spain
reghdfe T_PADW GDP_PC_Growth Log_T_Pop urban_percent if common==1 & ICOW_Colonizer == "Spain", absorb(iso3 Year) vce(cluster iso3)


*Table 7 lags and preceding year GDP per capita growth rate averages
*All models below have both country and year fixed effects 

*creating cid (number version of iso3) so I can time set it for lags
encode iso3, gen(cid)
xtset cid Year

*generating average of last three years, but did report 690 missing values genrated for values where they don't have data for the last 3 years in the earlier years reported.

*generated for 187 countries but for 23 years (1 reduntant) so 22 years. 
gen g_avg3 = (L.GDP_PC_Growth + L2.GDP_PC_Growth + L3.GDP_PC_Growth)/3

*doing the same for 5 year average just to test, but then generated 1072 missing values generated
gen g_avg5 = (L.GDP_PC_Growth + L2.GDP_PC_Growth + L3.GDP_PC_Growth + L4.GDP_PC_Growth + L5.GDP_PC_Growth)/5

*Regressions
*All models have both country and year fixed effects.

*Column 1: 1 year lag (using previous year GDP per capita growth rate)
reghdfe T_PADW L.GDP_PC_Growth Log_T_Pop urban_percent if common==1, absorb(iso3 Year) vce(cluster iso3)

*Column 2: 3 year average (using the average of the previous three years of GDP per capita growth rate)
reghdfe T_PADW g_avg3 Log_T_Pop urban_percent if common==1, absorb(iso3 Year) vce(cluster iso3)

*Column 3: 5 year average (using the average of the previous five years of GDP per capita growth rate)
reghdfe T_PADW g_avg5 Log_T_Pop urban_percent if common==1, absorb(iso3 Year) vce(cluster iso3)


*Table 8 bottom 30 percent 
*All models below have both country and year fixed effects 
*bottom 30% (I interperted this as an average for the countries, and looking at the associations in those 30 countries, because it wouldn't make sense to take the bottom 30% of country-years and divide the countries)

* country's average urban access (on your common sample)
capture drop U_c u_mean tag low_urban
gen U_c = U_PASDW if common==1
bysort iso3: egen u_mean = mean(U_c)

* one row per country, then find the 30th percentile across countries
egen tag = tag(iso3) if common==1
_pctile u_mean if tag==1, p(30)
display "30th percentile of average urban access: " r(r1)
gen low_urban = (u_mean <= r(r1)) if !missing(u_mean)

* checking for how many countries in each group
tab low_urban if tag==1

*regression of the association between urban access to improved water sources and GDP per capita growth rate among the bottom 30% of average urban access to improved water sources 
reghdfe U_PASDW GDP_PC_Growth Log_T_Pop urban_percent if common==1 & low_urban==1, absorb(iso3 Year) vce(cluster iso3)


*Appendix (Table 9)

*generate logged inflation for robustness checks (the reason its plus 1 to account for negative inflation values)
gen ln_infl = ln(1 + Inflation/100)


*generating common2 and common3 to keep the sample size consistent in country-year observations where all variables are present. 
gen common2 = !missing(T_PADW, R_PADW, U_PASDW, GDP_PC_Growth, Log_T_Pop, urban_percent,ln_infl)

gen common3 = !missing(T_PADW, R_PADW, U_PASDW, GDP_PC_Growth, Log_T_Pop, urban_percent,governance)

*observing regressions with governance and logged inflation values included as controls. 

*Column 1: Total Access of Improved Water Sources as the outcome variable (Original sample and regression)
reghdfe T_PADW GDP_PC_Growth Log_T_Pop urban_percent if common==1, absorb(iso3 Year) vce(cluster iso3)

*Column 2: the association between total access to improved water sources and gdp per capita growth rate when limited to sample size with logged inflation included
reghdfe T_PADW GDP_PC_Growth Log_T_Pop urban_percent if common2==1, absorb(iso3 Year) vce(cluster iso3)

*Column 3: the association between total access to improved water sources and gdp percapita growth rate when logged inflation is included as a control
reghdfe T_PADW GDP_PC_Growth Log_T_Pop urban_percent ln_infl if common2==1, absorb(iso3 Year) vce(cluster iso3)

*Column 4: the association between total access to improved water sources and gdp percapita growth rate when limited to the sample with governance included 
reghdfe T_PADW GDP_PC_Growth Log_T_Pop urban_percent if common3==1, absorb(iso3 Year) vce(cluster iso3)

*Column 5: the association between total access to improved water sources and gdp percapita growth rate when governance is included as a control
reghdfe T_PADW GDP_PC_Growth Log_T_Pop urban_percent governance if common3==1, absorb(iso3 Year) vce(cluster iso3)
