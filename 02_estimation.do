    clear all 
	set maxvar 120000

	
    ** SET UP MACROS 
    gl mbsf "INSERT PATHWAY TO MEDICARE DATA"
	gl data "INSERT PATHWAY TO ACTIVE SURVEY DATA"
	gl createddata "INSERT PATHWAY TO FOLDER FOR SAVED DATASETS"
	gl output "INSERT PATHWAY TO FOLDER FOR OUTPUT"
	gl log "INSERT PATHWAY TO FOLDER FOR LOG FILES"
	
	
	
	**********************************************
	** IMPUTATIONS FOR ADJUSTED MODELS **
	**********************************************		
	
	use "$createddata/master_regression", clear 
	
	g memt=mem_1*timefromtreatment 
	g spdt=spd_1*timefromtreatment 
	g reat=rea_1*timefromtreatment
	
	mi set wide 
	
	mi register imputed memory reasoning speed female white yrseduc_1 /// 
	agecats5yr2 agecats5yr3 agecats5yr4 marstat_married marstat_sepordiv marstat_widowed currentsmoker formersmoker ///
	site_penn site_indiana site_hrca site_jhu site_wayne rcode1 rcode2 rcode3 rcode4 rcode5 ///
	baseline_ischemicheart baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert ///
	mem_1 spd_1 rea_1 
	
	mi impute mvn memory reasoning speed female white yrseduc_1 /// 
	agecats5yr2 agecats5yr3 agecats5yr4 marstat_married marstat_sepordiv marstat_widowed currentsmoker formersmoker ///
	site_penn site_indiana site_hrca site_jhu site_wayne rcode1 rcode2 rcode3 rcode4 rcode5 ///
	baseline_ischemicheart baseline_ami baseline_atrial_fib baseline_chf baseline_diabetes baseline_hypert ///
	mem_1 spd_1 rea_1, add(10) rseed(1202) 
	
	
	gl covariates "i.female i.white yrseduc_1 i.agecats5yr2 i.agecats5yr3 i.agecats5yr4 marstat_married marstat_sepordiv marstat_widowed i.currentsmoker i.formersmoker i.site_penn i.site_indiana i.site_hrca i.site_jhu i.site_wayne i.rcode1 i.rcode2 i.rcode3 i.rcode4 i.rcode5 i.baseline_ischemicheart i.baseline_ami i.baseline_atrial_fib i.baseline_chf i.baseline_diabetes i.baseline_hypert"
	
	gl covariates0 "i.female i.white yrseduc_1 marstat_married marstat_sepordiv marstat_widowed i.currentsmoker i.formersmoker i.site_penn i.site_indiana i.site_hrca i.site_jhu i.site_wayne i.rcode1 i.rcode2 i.rcode3 i.rcode4 i.rcode5 i.baseline_ischemicheart i.baseline_ami i.baseline_atrial_fib i.baseline_chf i.baseline_diabetes i.baseline_hypert"	
	
	
	
	************************************************************
    ** MODEL 0 UNADJUSTED CAUSE-SPECIFIC BY AGE GROUP (TABLE 3)
    ************************************************************

	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr: stcox i.memory i.reasoning i.speed $covariates0 if agecats5yr1==1
	mi estimate, hr: stcox i.memory i.reasoning i.speed $covariates0 if agecats5yr2==1
	mi estimate, hr: stcox i.memory i.reasoning i.speed $covariates0 if agecats5yr3==1
	mi estimate, hr: stcox i.memory i.reasoning i.speed $covariates0 if agecats5yr4==1
	
	

	
    **************************************************
    ** MODEL 1 UNADJUSTED CAUSE-SPECIFIC 
    **************************************************

	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr: stcox i.memory i.reasoning i.speed 


	
    **********************************************************************
    ** MODEL 2 ADD IN TIME DEPENDENT INTERACTIONS IN PROGRAMMING STATEMENT 
    **********************************************************************
	
	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr: stcox i.memory i.reasoning i.speed	$covariates mem_1 spd_1 rea_1 memt spdt reat
	
	
	
    **********************************************************************
    ** MODEL 8 ADD IN TIME DEPENDENT INTERACTIONS IN PROGRAMMING STATEMENT 
    **********************************************************************

	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr post: stcox i.memory i.reasoning i.speed $covariates mem_1 spd_1 rea_1 memt spdt reat ///
	i.memory##i.agecats5yr2 i.memory##i.agecats5yr3 i.memory##i.agecats5yr4 ///
	i.reasoning##i.agecats5yr2 i.reasoning##i.agecats5yr3 i.reasoning##i.agecats5yr4 ///
	i.speed##i.agecats5yr2 i.speed##i.agecats5yr3 i.speed##i.agecats5yr4 
	
	
	lincom 1.memory+ 1.memory#1.agecats5yr2, hr
	lincom 1.memory+ 1.memory#1.agecats5yr3, hr
	lincom 1.memory+ 1.memory#1.agecats5yr4, hr
	
	lincom 1.reasoning+ 1.reasoning#1.agecats5yr2, hr
	lincom 1.reasoning+ 1.reasoning#1.agecats5yr3, hr
	lincom 1.reasoning+ 1.reasoning#1.agecats5yr4, hr
	
	lincom 1.speed+ 1.speed#1.agecats5yr2, hr
	lincom 1.speed+ 1.speed#1.agecats5yr3, hr
	lincom 1.speed+ 1.speed#1.agecats5yr4, hr
	
	
	
	
    **********************************************************************
    ** MODEL 3 UNADJUSTED BOOSTER 
    **********************************************************************

	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr: stcox i.memboost i.memnoboost i.spdboost i.spdnoboost i.reaboost i.reanoboost
	
	
	
	
    **********************************************************************
    ** MODEL 4 BOOSTER
    **********************************************************************
	
	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr: stcox i.memboost i.memnoboost i.spdboost i.spdnoboost i.reaboost i.reanoboost $covariates mem_1 spd_1 rea_1 memt spdt reat	
	

	
	
	
    **********************************************************************
    ** MODEL 5 MEMORY ADJUSTED 
    **********************************************************************

	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr: stcox i.memboost $covariates mem_1 spd_1 rea_1 memt spdt reat		
	

	
	
    **********************************************************************
    ** MODEL 6 SPEED ADJUSTED 
    **********************************************************************
	
	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr: stcox i.spdboost $covariates mem_1 spd_1 rea_1 memt spdt reat		
		
		
	
	
    **********************************************************************
    ** MODEL 7 REASONING ADJUSTED 
    **********************************************************************
	
	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr: stcox i.reaboost $covariates mem_1 spd_1 rea_1 memt spdt reat		
	
	
	
	
    **********************************************************************
    ** MODEL 9 MEMORY##AGECAT
    **********************************************************************
	
	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr post: stcox i.memboost $covariates mem_1 spd_1 rea_1 memt spdt reat ///
	i.memboost##i.agecats5yr2 i.memboost##i.agecats5yr3 i.memboost##i.agecats5yr4 
	
	lincom 1.memboost+1.memboost#1.agecats5yr2, hr
	lincom 1.memboost+1.memboost#1.agecats5yr3, hr
	lincom 1.memboost+1.memboost#1.agecats5yr4, hr

	
	
	
	
    **********************************************************************
    ** MODEL 10 SPEED##AGECAT
    **********************************************************************
	
	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr post: stcox i.spdboost $covariates mem_1 spd_1 rea_1 memt spdt reat ///
	i.spdboost##i.agecats5yr2 i.spdboost##i.agecats5yr3 i.spdboost##i.agecats5yr4 
	
	lincom 1.spdboost+1.spdboost#1.agecats5yr2, hr
	lincom 1.spdboost+1.spdboost#1.agecats5yr3, hr
	lincom 1.spdboost+1.spdboost#1.agecats5yr4, hr
	
	
	
	
    **********************************************************************
    ** MODEL 11 MEMORY##AGECAT
    **********************************************************************
	
	mi stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)	
	mi estimate, hr post: stcox i.reaboost $covariates mem_1 spd_1 rea_1 memt spdt reat ///
	i.reaboost##i.agecats5yr2 i.reaboost##i.agecats5yr3 i.reaboost##i.agecats5yr4 
	
	lincom 1.reaboost+1.reaboost#1.agecats5yr2, hr
	lincom 1.reaboost+1.reaboost#1.agecats5yr3, hr
	lincom 1.reaboost+1.reaboost#1.agecats5yr4, hr
	
	
	
	