    clear all 
	set maxvar 120000

	
    ** SET UP MACROS 
    gl mbsf "INSERT PATHWAY TO MEDICARE DATA"
	gl data "INSERT PATHWAY TO ACTIVE SURVEY DATA"
	gl createddata "INSERT PATHWAY TO FOLDER FOR SAVED DATASETS"
	gl output "INSERT PATHWAY TO FOLDER FOR OUTPUT"
	gl log "INSERT PATHWAY TO FOLDER FOR LOG FILES"
	
	
	**********************************************
	** READ IN 1999-2019 MBSF DATA **
	**********************************************
    use "$mbsf/MBSF_AB_1999", clear 
	
	forv year=2000/2005 {
		append using "$mbsf/MBSF_AB_`year'"
	}
	
	forv year=2006/2019 {
		append using "$mbsf/MBSF_ABCD_`year'"
	}
	
	rename *, lower
	
	sa "$createddata/mbsf_1999to2019", replace 
	
	
	
	**********************************************
	** READ IN 1999-2019 MBSF CC DATA **
	**********************************************
    use "$mbsf/MBSF_CC_1999", clear 
	
	forv year=2000/2019 {
		append using "$mbsf/MBSF_CC_`year'"
	}
	
	rename *, lower
	
	sa "$createddata/mbsfcc_1999to2019", replace 	
	
	
	
	**********************************************
	** MERGE MBSF TO MBSFCC **
	**********************************************	
	use "$createddata/mbsf_1999to2019", clear 
	merge 1:1 bid_active_1 bene_enrollmt_ref_yr using "$createddata/mbsfcc_1999to2019", gen(merge) 
	
	drop merge 
	sa "$createddata/mbsfandcc_1999to2019", replace 
	
	
	
	**********************************************
	** CONDUCT DATA MANAGEMENT **
	**********************************************		
	use "$createddata/mbsfandcc_1999to2019", clear 
	
	* Find observations who started on MA 
	gen mastart = (bene_hmo_cvrage_tot_mons>0 & bene_enrollmt_ref_yr==1999)
	bys bid_active_1 (bene_enrollmt_ref_yr): egen startma=max(mastart)
	
	* Sample restrictions 1: drop observations starting on MA.
	drop if startma==1   
	
	* MA definition 
	gen hmo = (bene_hmo_cvrage_tot_mons>0)  
	
	* Pull out year of ALZ if it occurs in the same year, flag. 
	gen adrd_year_dx = year(alzh_demen_ever)
	
	* Flag ADRD =1 in the first year of ADRD dx. 
	gen alzflag = 0
	    replace alzflag = 1 if adrd_year_dx == bene_enrollmt_ref_yr  & !mi(alzh_demen_ever)
	
	* Flag the year of death using the death date from MBSF 
	gen deathflag = 0 
	    replace deathflag = 1 if !mi(bene_death_dt)
	gen alive = 1
	    replace alive = 0 if !mi(bene_death_dt)
		
	* Baseline vascular conditions 
	loc u `""depression" "ischemicheart" "stroke_tia" "ami" "atrial_fib" "chf" "diabetes" "hypert""'
	
    forv i=1(1)8 {
		loc ii: word `i' of `u'
		gen baseline_`ii' = 0
		    replace baseline_`ii' = 1 if `ii'_ever<td(01jan2002)
	}
		
		
	* Time variables 
	** Called different variable names in different claims years  
	gen totalage = .
	    replace totalage=bene_age_at_end_ref_yr if bene_enrollmt_ref_yr<=2005 
	    replace totalage=age_at_end_ref_yr if bene_enrollmt_ref_yr>2005 
	
	
	* Make specific time variables 
	gen adrdyears = year(alzh_demen_ever)-year(bene_birth_dt)
	gen adrdyears65 = adrdyears - 65 
	
	
	* Apply death dates to all years 
	rename bene_death_dt bene_death_dt_orig 
	gen bene_death_dt = 0 
	    replace bene_death_dt = bene_death_dt_orig if !mi(bene_death_dt_orig)
		format bene_death_dt %td 
		
	bys bid_active_1 (bene_enrollmt_ref_yr): egen bene_death_dt_max = max(bene_death_dt)
	replace bene_death_dt_max = . if bene_death_dt_max==0 
	drop bene_death_dt
	rename bene_death_dt_max bene_death_dt
	format bene_death_dt %td 
	
	
	* Create main outcomes- will recode later for the models
	gen oldstatus = . 
	    * Dead and not on HMO that year, and not ADRD dx. 
	    replace oldstatus = 1 if hmo!=1 & deathflag==1 & alzflag!=1 
		* ADRD and not on HMO that year (could die that year, but will be counted as ADRD first)
		replace oldstatus = 2 if hmo!=1 & alzflag==1 
		* Alive, no disease, no HMO
		replace oldstatus = 0 if hmo!=1 & alzflag!=1 & deathflag!=1 
		* If enrolled in MA, then censor. 
		replace oldstatus = 3 if hmo ==1 
	
	
	* Final observed age as years over 65. 
	gen age = .
	    replace age = totalage - 65 if inlist(oldstatus,0,1,3)
		replace age = adrdyears65 if oldstatus==2 
		
		
    * Censor people who are still alive at the end 
	bys bid_active_1: egen total_oldstatus=total(oldstatus)
	gen stillalive_ind=(total_oldstatus==0)
	
	
	
	preserve
	
	keep if stillalive_ind==1
	
	foreach var of varlist age bene_enrollmt_ref_yr baseline_depression-baseline_hypert hmo {
		bys bid_active_1 (bene_enrollmt_ref_yr): egen max_`var' = max(`var')
		drop `var'
		rename max_`var' `var'
	}
	
	bys bid_active_1 (bene_enrollmt_ref_yr): gen tag=cond(_N==1,0,_n)
	keep if tag<=1 
	drop tag oldstatus 
	rename total_oldstatus oldstatus

	tempfile censored 
	sa `censored', replace 
		
	restore  
	
	
	* Exlucde those censored at the end (still alive)
	drop if stillalive_ind==1 
	
	gen group="N" if oldstatus==0
	    replace group="P" if inlist(oldstatus, 1,2,3)
		
	keep if group =="P"
	
	bys bid_active_1 (bene_enrollmt_ref_yr): gen tag=cond(_N==1,0,_n)
	keep if tag<=1 
	drop tag 
	
	append using `censored'
	
	
	* Generate new CCW status
	gen ccwstatus = .
	    replace ccwstatus = 0 if oldstatus==0 
		replace ccwstatus = 1 if oldstatus==1 
		replace ccwstatus = 2 if oldstatus==2 
		replace ccwstatus = 0 if oldstatus==3 
	
	*drop oldstatus
	
	sa "$createddata/mbsfandcc_intermediate", replace 
	
	
	
	**********************************************
	** MEGING DATASETS **
	**********************************************	
	
	* Read in the xwalk data 
	use "$data/active_research_xwalk_202306", clear 
	rename *, lower 
	
	merge 1:1 survey_psuedo_id using "$data/csvsurv", gen(merge0)
	keep if merge0==3
	
	* Drop age since we need to bring the variable from mbsfandcc
	drop age 
	
	* There's one beneid linked to two psuedo survey ID 
	bys bid_active_1: gen tag=cond(_N==1,0,_n)
	keep if tag<=1
	drop tag 
	
	* Merge with the cleaned mbsfandcc data 
	merge 1:1 bid_active_1 using "$createddata/mbsfandcc_intermediate", gen(merge1)
	
	keep if merge1==3 
	drop merge1 
	
	
	
	**********************************************
	** CREATE VARIABLES FOR REGRESSION **
	**********************************************	
	
    gen treatment = .
        replace treatment = 1 if intgrp_1=="1 Memory"|intgrp_1=="2 Reasoning"|intgrp_1=="3 Speed"
	    replace treatment = 0 if intgrp_1=="4 Control"
		
	gen tgroup = .
	    replace tgroup = 1 if intgrp_1=="1 Memory"
		replace tgroup = 2 if intgrp_1=="2 Reasoning"
		replace tgroup = 3 if intgrp_1=="3 Speed"
		replace tgroup = 4 if intgrp_1=="4 Control"
		
		lab define tlabel  1 "Memory" 2 "Reasoning" 3 "Speed" 4 "Control"
		lab values tgroup tlabel
		

    * Generate dummies for treatment 
	gen memory=(intgrp_1=="1 Memory")
	gen reasoning=(intgrp_1=="2 Reasoning")
	gen speed=(intgrp_1=="3 Speed")
	gen control=(intgrp_1=="4 Control")
    
	* Baseline age as years over 65
	gen over65 = age_1 - 65 
	
	* Time from treatment (in years)
	gen timefromtreatment = age - over65 
	drop if timefromtreatment<=0 
	
	* Use survey gender, claims is not reliable and missing many. 
	gen female =.
	    replace female = 1 if female_1 == "female"
		replace female = 0 if female_1 == "male"
		
	* Use survey race 
	gen white =0
	    replace white = 1 if race_1=="1 White"
		
	* Generate dummies for marital status 
	gen marstat_married = (marstat_1=="1 Married") 
	    replace marstat_married = . if marstat_1==""
	
	gen marstat_sepordiv = (marstat_1=="3 Separated"|marstat_1=="4 Divorced")
	    replace marstat_sepordiv = . if marstat_1==""	
	
	gen marstat_widowed = (marstat_1=="5 Widowed")
	    replace marstat_widowed = . if marstat_1==""	
	
	gen marstat_single = (marstat_1=="6 Single")
	    replace marstat_single = . if marstat_1==""	
	
	
	* Recode smoking status 
	gen currentsmoker = (smokenow_1==1)
	gen formersmoker = (smokenow_1==2)
	
	
	* Generate dummies for sites 
	gen site_alabama = (site_1=="1 Alabama")
	gen site_indiana = (site_1=="2 Indiana")
	gen site_hrca = (site_1=="3 HRCA")
	gen site_jhu = (site_1=="4 JHU")
	gen site_wayne = (site_1=="5 Wayne State")
	gen site_penn = (site_1=="6 Penn State")
	
	
	* Generate dummies for replicate codes 
	gen rcode1=(replcode_1==1)
	gen rcode2=(replcode_1==2)
	gen rcode3=(replcode_1==3)
	gen rcode4=(replcode_1==4)
	gen rcode5=(replcode_1==5)
	gen rcode6=(replcode_1==6)
	
	
	* Generate education dummies 
	gen educdum1 = (yrseduc_1 < 12)
	gen educdum2 = (yrseduc_1 == 12)
	gen educdum3 = (yrseduc_1 > 12 & yrseduc_1 < 16)
	gen educdum4 = (yrseduc_1 >= 16)
	
	
	* Generate dummies for booster 
	gen memboost = (memory==1 & booster_1==1)
	gen reaboost = (reasoning==1 & booster_1==1)
	gen spdboost = (speed==1 & booster_1==1)

	gen memnoboost = (memory==1 & booster_1==0)
	gen reanoboost = (reasoning==1 & booster_1==0)
	gen spdnoboost = (speed==1 & booster_1==0)
	
	
	* Other variables needed for tables and regressions
	 gen mortality = (bene_death_dt>0 & !mi(bene_death_dt))
	 gen ageadrd = age if ccwstatus ==2 & age !=. //age of ADRD 
	 gen agedeath = age if ccwstatus ==1 & age !=. //age at death for those on FFS 
	 gen agedeathall = age + 65 if mortality == 1 & age !=. //age at death for whole sample 
	 gen boosterelig =(int_sess_1>=8) 
	     replace boosterelig = . if int_sess_1==. 
		 
	 * New age cats dummies 
	 gen finalage= age+65 
	 gen agecats5yr1=(age_1>=65 & age_1<=69)
	 gen agecats5yr2=(age_1>=70 & age_1<=74)
	 gen agecats5yr3=(age_1>=75 & age_1<=79)
	 gen agecats5yr4=(age_1>=80)
	 
     * Overall age cats
	 gen agecats5yr = . 
	     replace agecats5yr = 1 if age_1>=65 & age_1<=69
		 replace agecats5yr = 2 if age_1>=70 & age_1<=74
	     replace agecats5yr = 3 if age_1>=75 & age_1<=79
		 replace agecats5yr = 4 if age_1>=80
	 
	 
     * Keep needed variables 
	 keep survey_psuedo_id bid_active_1 bene_enrollmt_ref_yr bene_death_dt ///IDENTIFIERS
     finalage age ccwstatus timefromtreatment alzflag ///OUTCOMES
	 intgrp_1 memory reasoning speed control treatment ///TREATMENT
	 over65 age_1 agecats5yr1 agecats5yr2 agecats5yr3 agecats5yr4 agecats5yr ///BASELINE AGE
	 white race_1 ///RACE 
	 female ///GENDER
	 mem_1 spd_1 rea_1 ///FACTOR SCORES               
	 yrseduc_1 educdum1 educdum2 educdum3 educdum4 ///CONTINUOUS YEARS OF EDUCATION
	 baseline_depression baseline_ischemicheart baseline_stroke_tia baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert ///BASELINE VASCULAR INDICATORS
 	 cesdtot_1 ///DEPRESSION SCORE
	 health_g_1 ///SELF-RATED SCORE
	 marstat_married marstat_sepordiv marstat_widowed marstat_single marstat_1 ///MARITAL STATUS
	 currentsmoker formersmoker ///SMOKING STATUS
	 site_1 site_alabama site_indiana site_hrca site_jhu site_wayne site_penn ///SITE
	 rcode1 rcode2 rcode3 rcode4 rcode5 rcode6 ///REPLICATE CODE
	 int_sess_1 boosterelig booster_1 memboost memnoboost spdboost spdnoboost reaboost reanoboost ///BOOSTER
	 mortality hmo agedeathall pic3_1 pic2_1 pic1_1 ///
	 c2a_1 c2b_1 c2c_1 c2d_1 c2e_1 c2f_1 c2g_1 c2h_1 c2i_1 c3a_1 c3b_1 c4a_1 c4b_1 c4c_1 oldstatus
	
	
	* Label variables 
	lab var agedeathall "Age at death, if died before Dec 31, 2019"
	lab var treatment "Any treatment"
	lab var timefromtreatment "Time from Treatment"
	lab var age "Age at last observation" 
	lab var mem_1 "Memory Factor Score"
	lab var spd_1 "Processing Speed Factor Score"
	lab var rea_1 "Reasoning Factor Score"
	lab var white "White Race"
	lab var cesdtot_1 "Depressive Symptoms" 
	lab var over65 "Baseline years over age 65" 
	lab var age_1 "Baseline age in years" 
	lab var female "Female"
	lab var baseline_stroke_tia "Stroke"
	lab var baseline_ischemicheart "Ischemia"
	lab var baseline_ami "Acute myocardial infarction"
	lab var baseline_atrial_fib "Atrial fibrillation"
	lab var baseline_chf "Congestive heart failure"
	lab var baseline_diabetes "Diabetes"
	lab var baseline_hypert "Hypertension"
	lab var currentsmoker "Current Smoker"
	lab var formersmoker "Former Smoker"
	lab var educdum1 "Baseline Education, Less than 12 years"
	lab var educdum2 "Baseline Education, 12 years"
	lab var educdum3 "Baseline Education, 12-16 years"
	lab var educdum4 "Baseline Education, 16 years or more"
	lab var yrseduc_1 "Years of education"
	lab var rcode1 "Replicate code 1"
	lab var rcode2 "Replicate code 2"
	lab var rcode3 "Replicate code 3"
	lab var rcode4 "Replicate code 4"
	lab var rcode5 "Replicate code 5"
	lab var site_penn "Site-Penn"
	lab var site_indiana "Site-Indiana"
	lab var site_hrca "Site-HRCA"
	lab var site_jhu "Site-JHU"
	lab var site_wayne "Site-Wayne"  
	lab var site_alabama "Site-Alabama"
	lab var marstat_married "Married"
	lab var marstat_sepordiv "Separated/Divorced"
	lab var marstat_widowed "Widowed"
	lab var marstat_single "Single"
	lab var mortality "Mortality"
	lab var boosterelig "Booster Eligible"
	lab var hmo "Enrolled in MA prior to death"
	lab var agecats5yr1 "Baseline age: 65-69 Years"
    lab var agecats5yr2 "Baseline age: 70-74 Years"
    lab var agecats5yr3 "Baseline age: 75-79 Years"
    lab var agecats5yr4 "Baseline age: >79 Years" 	 
	 
	 
	* Need to reverse PIC1 and PIC2 for the control beliefs 
	gen rpic3_1=. 	
	forv x=1/32 {
		loc y= 37-`x'
		replace rpic3_1=`x' if pic3_1==`y'
	}
	 
	 
	gen rpic2_1=. 	
	forv x=1/32 {
		loc y= 37-`x'
		replace rpic2_1=`x' if pic2_1==`y'
	}	 
	
	
	egen controlbel = rowmean(pic1_1 rpic2_1 rpic3_1)
	gen ilocus = pic1_1
	egen elocus = rowmean(pic2_1 pic3_1)
	 
	egen mfqforget = rowmean(c2a_1 c2b_1 c2c_1 c2d_1 c2e_1 c2f_1 c2g_1 c2h_1 c2i_1 c3a_1 c3b_1 c4a_1 c4b_1 c4c_1)
	 
	*keep if cesdtot_1 !=. 
	*keep if controlbel !=. 
	
	
	* Standardize the variables of interest 
	su mfqforget ilocus elocus controlbel
	
	gen mfqforget_std= (mfqforget-5.006168)/1.23073
	gen ilocus_std= (ilocus-30.95683)/4.48919
	gen elocus_std= (elocus-16.24372)/6.090289
	gen controlbel_std= (controlbel-24.15428)/4.991512
	 
	
	lab var controlbel_std "Control beliefs"
	lab var ilocus_std "Internal control beliefs"
	lab var elocus_std "External control beliefs" 
	
	
	** Two benes had enrolled in HMO before enrolled the ACTIVE, resulting in negative timefromtreatment 
	drop if bid_active_1=="SUPPRESSED ID"| bid_active_1=="SUPPRESSED ID"

	sa "$createddata/master_regression", replace 
	
	