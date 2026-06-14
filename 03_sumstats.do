    clear all 
	set maxvar 120000

	
    ** SET UP MACROS 
    gl mbsf "INSERT PATHWAY TO MEDICARE DATA"
	gl data "INSERT PATHWAY TO ACTIVE SURVEY DATA"
	gl createddata "INSERT PATHWAY TO FOLDER FOR SAVED DATASETS"
	gl output "INSERT PATHWAY TO FOLDER FOR OUTPUT"
	gl log "INSERT PATHWAY TO FOLDER FOR LOG FILES"
	
	
	
	**********************************************
	** Summary Statistics **
	**********************************************		
	
	use "$createddata/master_regression", clear 
	gen death=( bene_death_dt !=.)
	
	//stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	//sts graph if agecats5yr2==1 & timefromtreatment<=20, cumhaz by(intgrp_1)
	
	su age_1 agecats5yr1 agecats5yr2 agecats5yr3 agecats5yr4 female white yrseduc_1 marstat_married marstat_sepordiv marstat_widowed marstat_single currentsmoker formersmoker baseline_ischemicheart baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert mem_1 spd_1 rea_1 site_penn site_indiana site_hrca site_jhu site_wayne site_alabama  death agedeathall hmo if memory==1
	

	su age_1 agecats5yr1 agecats5yr2 agecats5yr3 agecats5yr4 female white yrseduc_1 marstat_married marstat_sepordiv marstat_widowed marstat_single currentsmoker formersmoker baseline_ischemicheart baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert mem_1 spd_1 rea_1 site_penn site_indiana site_hrca site_jhu site_wayne site_alabama  death agedeathall hmo if speed==1 
	
		
	su age_1 agecats5yr1 agecats5yr2 agecats5yr3 agecats5yr4 female white yrseduc_1 marstat_married marstat_sepordiv marstat_widowed marstat_single currentsmoker formersmoker baseline_ischemicheart baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert mem_1 spd_1 rea_1 site_penn site_indiana site_hrca site_jhu site_wayne site_alabama  death agedeathall hmo if reasoning==1 
	
	
	su age_1 agecats5yr1 agecats5yr2 agecats5yr3 agecats5yr4 female white yrseduc_1 marstat_married marstat_sepordiv marstat_widowed marstat_single currentsmoker formersmoker baseline_ischemicheart baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert mem_1 spd_1 rea_1 site_penn site_indiana site_hrca site_jhu site_wayne site_alabama  death agedeathall hmo if control==1 

	
	
	* Table 2
	foreach var of varlist memboost reaboost spdboost memnoboost reanoboost spdnoboost {
		gen ind_`var'=(`var'==1 & ccwstatus==2)
		ta ind_`var' if `var'==1 & boosterelig==1
	}

	foreach var of varlist memory reasoning speed control {
		gen ind_`var'=(`var'==1 & ccwstatus==2)
		ta ind_`var' if `var'==1 & boosterelig==0
		ta ind_`var' if `var'==1, m
	}
	
	
	
	
	
********************************************************************************
** Table S1 **
********************************************************************************

use "$data/csvsurv", clear 

keep age_1 female_1 race_1 mem_1 spd_1 rea_1 smokenow_1 yrseduc_1 site_1 marstat_1 intgrp_1

		
	* Use survey race 
	gen white =0
	    replace white = 1 if race_1=="1 White"
		
	* Recode smoking status 
	gen currentsmoker = (smokenow_1==1)
	gen formersmoker = (smokenow_1==2)
	
	
	* Use survey gender, claims is not reliable and missing many. 
	gen female =.
	    replace female = 1 if female_1 == "female"
		replace female = 0 if female_1 == "male"
		
	* Generate dummies for marital status 
	gen marstat_encode=.
	    replace marstat_encode=1 if marstat_1=="1 Married"
		replace marstat_encode=2 if marstat_1=="3 Separated"|marstat_1=="4 Divorced"
		replace marstat_encode=3 if marstat_1=="5 Widowed"
		replace marstat_encode=4 if marstat_1=="6 Single"
	
	
	* Generate dummies for sites 
	gen site_encode=.
	    replace site_encode=1 if site_1=="1 Alabama"
		replace site_encode=2 if site_1=="2 Indiana"
		replace site_encode=3 if site_1=="3 HRCA"
		replace site_encode=4 if site_1=="4 JHU"
		replace site_encode=5 if site_1=="5 Wayne State"
		replace site_encode=6 if site_1=="6 Penn State"
		
		
	* Generate intervention group variable 
	gen tgroup = .
	    replace tgroup = 1 if intgrp_1=="1 Memory"
		replace tgroup = 2 if intgrp_1=="2 Reasoning"
		replace tgroup = 3 if intgrp_1=="3 Speed"
		replace tgroup = 4 if intgrp_1=="4 Control"
		
		lab define tlabel  1 "Memory" 2 "Reasoning" 3 "Speed" 4 "Control"
		lab values tgroup tlabel
		
keep age_1 female white mem_1 spd_1 rea_1 currentsmoker formersmoker yrseduc_1 marstat_encode site_encode tgroup

gen group=0

sa "$createddata/origdemo.dta", replace



use "$createddata/master_regression", clear 

keep age_1 female race_1 mem_1 spd_1 rea_1 yrseduc_1 site_1 marstat_1 currentsmoker formersmoker intgrp_1

	* Use survey race 
	gen white =0
	    replace white = 1 if race_1=="1 White"
		
	* Generate dummies for marital status 
	gen marstat_encode=.
	    replace marstat_encode=1 if marstat_1=="1 Married"
		replace marstat_encode=2 if marstat_1=="3 Separated"|marstat_1=="4 Divorced"
		replace marstat_encode=3 if marstat_1=="5 Widowed"
		replace marstat_encode=4 if marstat_1=="6 Single"
	
	
	* Generate dummies for sites 
	gen site_encode=.
	    replace site_encode=1 if site_1=="1 Alabama"
		replace site_encode=2 if site_1=="2 Indiana"
		replace site_encode=3 if site_1=="3 HRCA"
		replace site_encode=4 if site_1=="4 JHU"
		replace site_encode=5 if site_1=="5 Wayne State"
		replace site_encode=6 if site_1=="6 Penn State"
		
		
	* Generate intervention group variable 
	gen tgroup = .
	    replace tgroup = 1 if intgrp_1=="1 Memory"
		replace tgroup = 2 if intgrp_1=="2 Reasoning"
		replace tgroup = 3 if intgrp_1=="3 Speed"
		replace tgroup = 4 if intgrp_1=="4 Control"
		
		lab define tlabel  1 "Memory" 2 "Reasoning" 3 "Speed" 4 "Control"
		lab values tgroup tlabel
		
keep age_1 female white mem_1 spd_1 rea_1 currentsmoker formersmoker yrseduc_1 marstat_encode site_encode tgroup

gen group=1

sa "$createddata/regdemo.dta", replace


use "$createddata/origdemo.dta", clear 
append using "$createddata/regdemo.dta"

foreach var of varlist age_1 female white mem_1 spd_1 rea_1 currentsmoker formersmoker yrseduc_1 {
	
	ttest `var' if tgroup==1, by(group)
}

foreach var of varlist age_1 female white mem_1 spd_1 rea_1 currentsmoker formersmoker yrseduc_1 {
	
	ttest `var' if tgroup==2, by(group)
}

foreach var of varlist age_1 female white mem_1 spd_1 rea_1 currentsmoker formersmoker yrseduc_1 {
	
	ttest `var' if tgroup==3, by(group)
}

foreach var of varlist age_1 female white mem_1 spd_1 rea_1 currentsmoker formersmoker yrseduc_1 {
	
	ttest `var' if tgroup==4, by(group)
}

forv i=1/4 {
	ta group marstat_encode if tgroup==`i', chi2
}

forv i=1/4 {
	ta group site_encode if tgroup==`i', chi2
}



********************************************************************************
** Table S2 **
********************************************************************************

use "$createddata/master_regression", clear 

keep age_1 female race_1 mem_1 spd_1 rea_1 yrseduc_1 site_1 marstat_1 currentsmoker formersmoker intgrp_1 baseline_ischemicheart baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert

	* Use survey race 
	gen white =0
	    replace white = 1 if race_1=="1 White"
		
	* Generate dummies for marital status 
	gen marstat_encode=.
	    replace marstat_encode=1 if marstat_1=="1 Married"
		replace marstat_encode=2 if marstat_1=="3 Separated"|marstat_1=="4 Divorced"
		replace marstat_encode=3 if marstat_1=="5 Widowed"
		replace marstat_encode=4 if marstat_1=="6 Single"
	
	
	* Generate dummies for sites 
	gen site_encode=.
	    replace site_encode=1 if site_1=="1 Alabama"
		replace site_encode=2 if site_1=="2 Indiana"
		replace site_encode=3 if site_1=="3 HRCA"
		replace site_encode=4 if site_1=="4 JHU"
		replace site_encode=5 if site_1=="5 Wayne State"
		replace site_encode=6 if site_1=="6 Penn State"
		
		
	* Generate intervention group variable 
	gen tgroup = .
	    replace tgroup = 1 if intgrp_1=="1 Memory"
		replace tgroup = 2 if intgrp_1=="2 Reasoning"
		replace tgroup = 3 if intgrp_1=="3 Speed"
		replace tgroup = 4 if intgrp_1=="4 Control"
		
		lab define tlabel  1 "Memory" 2 "Reasoning" 3 "Speed" 4 "Control"
		lab values tgroup tlabel
		
keep age_1 female white mem_1 spd_1 rea_1 currentsmoker formersmoker yrseduc_1 marstat_encode site_encode tgroup baseline_ischemicheart baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert


foreach var of varlist age_1 female white baseline_ischemicheart baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert mem_1 spd_1 rea_1 currentsmoker formersmoker yrseduc_1 {
	ttest `var' if (tgroup==1|tgroup==4), by(tgroup)
}

foreach var of varlist age_1 female white baseline_ischemicheart baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert mem_1 spd_1 rea_1 currentsmoker formersmoker yrseduc_1 {
	ttest `var' if (tgroup==2|tgroup==4), by(tgroup)
}

foreach var of varlist age_1 female white baseline_ischemicheart baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert mem_1 spd_1 rea_1 currentsmoker formersmoker yrseduc_1 {
	ttest `var' if (tgroup==3|tgroup==4), by(tgroup)
}
	
forv i=1/3 {
	ta tgroup marstat_encode if (tgroup==`i'|tgroup==4), chi2
}	

forv i=1/3 {
	ta tgroup site_encode if (tgroup==`i'|tgroup==4), chi2
}	






	**********************************************
	** FIGURE **
	**********************************************		
	clear all
	use "$createddata/master_regression", clear 
	
	g memt=mem_1*timefromtreatment 
	g spdt=spd_1*timefromtreatment 
	g reat=rea_1*timefromtreatment
	

	
	gl covariates3 "i.female i.white yrseduc_1 marstat_married marstat_sepordiv marstat_widowed i.currentsmoker i.formersmoker i.site_penn i.site_indiana i.site_hrca i.site_jhu i.site_wayne i.rcode1 i.rcode2 i.rcode3 i.rcode4 i.rcode5 i.baseline_ischemicheart i.baseline_ami i.baseline_atrial_fib i.baseline_chf i.baseline_diabetes i.baseline_hypert"
	

    **********************************************************************
    ** MODEL 8 ADD IN TIME DEPENDENT INTERACTIONS IN PROGRAMMING STATEMENT 
    **********************************************************************

	stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
    stcrreg i.memory i.reasoning i.speed $covariates3 mem_1 spd_1 rea_1 memt spdt reat if agecats5yr1==1, compete(ccwstatus==1)
	
	
	/* Comment out; this is just to get the legend; stata graph combine does not support common legend; the user-written command that does what we need is unavailable on this server :(
	** predicted cumulative incidence
	stcurve, cif at1(memory==1) at2(reasoning==1) at3(speed==1) at4(memory==0 reasoning==0 speed==0) ///
	title ("Cumulative incidence of event") xtitle (Time from Treatment) ///
	subtitle ("Baseline Age 65-69 Years Old") ylabel(0(0.1)0.8) xlabel(0(5)25) ///
	legend (label(1 "Memory") label(2 "Reasoning") label(3 "Speed") label(4 "Control") pos(6) row(2)) 
	*/
	

	** predicted cumulative incidence
	stcurve, cif at1(memory==1) at2(reasoning==1) at3(speed==1) at4(memory==0 reasoning==0 speed==0) ///
	title ("Cumulative incidence of event") xtitle (Time from Treatment) ///
	subtitle ("Baseline Age 65-69 Years Old") ylabel(0(0.1)0.8) xlabel(0(5)25) ///
	legend (off) saving(figure1)
	
	
	
	
	stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
    stcrreg i.memory i.reasoning i.speed $covariates3 mem_1 spd_1 rea_1 memt spdt reat if agecats5yr2==1, compete(ccwstatus==1)
	
	** predicted cumulative incidence
	stcurve, cif at1(memory==1) at2(reasoning==1) at3(speed==1) at4(memory==0 reasoning==0 speed==0) ///
	title ("Cumulative incidence of event") xtitle (Time from Treatment) ///
	subtitle ("Baseline Age 70-74 Years Old") ylabel(0(0.1)0.8) xlabel(0(5)25) ///
	legend (off) saving(figure2)

	

	
	
	stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
    stcrreg i.memory i.reasoning i.speed $covariates3 mem_1 spd_1 rea_1 memt spdt reat if agecats5yr3==1, compete(ccwstatus==1)
	
	** predicted cumulative incidence
	stcurve, cif at1(memory==1) at2(reasoning==1) at3(speed==1) at4(memory==0 reasoning==0 speed==0) ///
	title ("Cumulative incidence of event") xtitle (Time from Treatment) ///
	subtitle ("Baseline Age 75-80 Years Old") ylabel(0(0.1)0.8) xlabel(0(5)25) ///
	legend (off) saving(figure3)
	

	
	stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
    stcrreg i.memory i.reasoning i.speed $covariates3 mem_1 spd_1 rea_1 memt spdt reat if agecats5yr4==1, compete(ccwstatus==1)
	
	** predicted cumulative incidence
	stcurve, cif at1(memory==1) at2(reasoning==1) at3(speed==1) at4(memory==0 reasoning==0 speed==0) ///
	title ("Cumulative incidence of event") xtitle (Time from Treatment) ///
	subtitle ("Baseline Age 80+ Years Old") ylabel(0(0.1)0.8) xlabel(0(5)25) ///
 	legend (off) saving(figure4)
	

	gr combine figure1.gph figure2.gph figure3.gph figure4.gph 
	
	graph export "$output/Figure_Coe.jpg", replace 	