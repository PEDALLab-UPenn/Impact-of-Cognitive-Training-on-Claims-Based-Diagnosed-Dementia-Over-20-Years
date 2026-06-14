    clear all 
	set maxvar 120000

	
    ** SET UP MACROS 
    gl mbsf "INSERT PATHWAY TO MEDICARE DATA"
	gl data "INSERT PATHWAY TO ACTIVE SURVEY DATA"
	gl createddata "INSERT PATHWAY TO FOLDER FOR SAVED DATASETS"
	gl output "INSERT PATHWAY TO FOLDER FOR OUTPUT"
	gl log "INSERT PATHWAY TO FOLDER FOR LOG FILES"
	
	
	
*************************************************************************************	
	** Run the proportionality test **
	
	use "$createddata/master_regression", clear 
	
    
	** CS: The cov list below is specifically for Norma's paper
	gl covariates "i.female i.white i.agecats5yr2 i.agecats5yr3 i.agecats5yr4 i.currentsmoker i.formersmoker i.site_penn i.site_indiana i.site_hrca i.site_jhu i.site_wayne i.rcode1 i.rcode2 i.rcode3 i.rcode4 i.rcode5 i.baseline_ischemicheart i.baseline_ami i.baseline_atrial_fib i.baseline_chf i.baseline_diabetes i.baseline_hypert yrseduc_1 marstat_married marstat_sepordiv marstat_widowed mem_1 spd_1 rea_1"
	


	** Schoenfeld: Test for the proportionality assumption 
	stset timefromtreatment, id(bid_active_1) failure(ccwstatus==2)
	*stcox i.memory i.reasoning i.speed $covariates, schoenfeld(sch*) scaledsch(sca*)
	
	stcox i.memory i.reasoning i.speed $covariates
	
	predict residual* if e(sample), schoenfeld 
	
	gen time_log=log(_t)
	egen time_rank=rank(_t)
	
	
	
		local label: variable label residual2
		
		reg residual2 _t
		estimates store model12
		
		reg residual2 time_log
		estimates store model22
		
		reg residual2 time_rank
		estimates store model32
		
		etable, estimates(model12 model22 model32) ///
		keep(_t time_log time_rank) ///
		showstars showstarsnote cstat(_r_b) cstat(_r_ci, nformat(%6.3f) cidelimiter(,)) ///
		title("Table 1: `label'") ///
		column(index) ///
		export("$output/cox_proportionality_check_coe.xlsx", replace)
		
		local count=1
	
	forv i=4(2)52 {
		
		local count=`count'+12
		local label: variable label residual`i'
		
		reg residual`i' _t
		estimates store model1`i'
		
		reg residual`i' time_log
		estimates store model2`i'
		
		reg residual`i' time_rank
		estimates store model3`i'
		
		etable, estimates(model1`i' model2`i' model3`i') ///
		keep(_t time_log time_rank) ///
		showstars showstarsnote cstat(_r_b) cstat(_r_ci, nformat(%6.3f) cidelimiter(,)) ///
		title("Table `i': `label'") ///
		column(index) ///
		export("$output/cox_proportionality_check_coe.xlsx", cell(A`count') modify)
		
	}
	
	 
	    local count=-11
		
	forv i=53/59 {
		
		local count=`count'+12
		local label: variable label residual`i'
		
		reg residual`i' _t
		estimates store model1`i'
		
		reg residual`i' time_log
		estimates store model2`i'
		
		reg residual`i' time_rank
		estimates store model3`i'
		
		etable, estimates(model1`i' model2`i' model3`i') ///
		keep(_t time_log time_rank) ///
		showstars showstarsnote cstat(_r_b) cstat(_r_ci, nformat(%6.3f) cidelimiter(,)) ///
		title("Table `i': `label'") ///
		column(index) ///
		export("$output/cox_proportionality_check_coe.xlsx", cell(J`count') modify)
		
	}
	

*stphtest, detail 
*estat phtest, detail
	
	
	
	