/*****************************************************************************
* Program: Sleep Disorder Analysis - CORRECTED (Institutional Pattern)
* Author: Ursulla
* Date: March 2, 2026
* Purpose: Identify sleep disorders using institutional coding pattern
*          Based on supervisor's guidance: F51, G47, G31 codes
*          Using substr(dx,1,3) matching like other students
*****************************************************************************/

OPTIONS COMPRESS=YES;

LIBNAME out '\\main.vast.pennstatehealth.net\Files\Depts\PHS\Market_Scan\Li_students\Ursulla\output_files';

PROC PRINTTO LOG='\\main.vast.pennstatehealth.net\Files\Depts\PHS\Market_Scan\Li_students\Ursulla\log_files\Sleep_Corrected_Analysis.log' NEW;
RUN;

TITLE1 "Sleep Disorder Analysis - Corrected Using Institutional Pattern";

/* Define sleep disorder codes - same as other students */
%let insomnia_dx = 'F51','G47','G31';

/*****************************************************************************
* STEP 1: SEARCH INPATIENT CLAIMS FOR SLEEP DISORDERS
*****************************************************************************/

TITLE2 "Step 1: Processing Inpatient Claims";

data work.inp_sleep;
    set out.inp_all_claims_asd;
    
    /* Create sleep disorder indicator */
    insomnia_ind = 0;
    
    /* Check all diagnosis codes using first 3 characters */
    array dx[15] dx1-dx15;
    
    do i = 1 to dim(dx);
        if not missing(dx[i]) then do;
            if substr(dx[i],1,3) in (&insomnia_dx) then do;
                insomnia_ind = 1;
                leave;
            end;
        end;
    end;
    
    /* Keep only records with sleep disorders */
    if insomnia_ind = 1;
    
    drop i;
run;

/* Get unique patients from inpatient */
proc sort data=work.inp_sleep out=work.inp_sleep_unique nodupkey;
    by ENROLID;
run;

/*****************************************************************************
* STEP 2: SEARCH OUTPATIENT CLAIMS FOR SLEEP DISORDERS
*****************************************************************************/

TITLE2 "Step 2: Processing Outpatient Claims";

data work.out_sleep;
    set out.out_all_claims_asd;
    
    /* Create sleep disorder indicator */
    insomnia_ind = 0;
    
    /* Check all diagnosis codes using first 3 characters */
    array dx[4] dx1-dx4;
    
    do i = 1 to dim(dx);
        if not missing(dx[i]) then do;
            if substr(dx[i],1,3) in (&insomnia_dx) then do;
                insomnia_ind = 1;
                leave;
            end;
        end;
    end;
    
    /* Keep only records with sleep disorders */
    if insomnia_ind = 1;
    
    drop i;
run;

/* Get unique patients from outpatient */
proc sort data=work.out_sleep out=work.out_sleep_unique nodupkey;
    by ENROLID;
run;

/*****************************************************************************
* STEP 3: COMBINE INPATIENT AND OUTPATIENT UNIQUE PATIENTS
*****************************************************************************/

TITLE2 "Step 3: Combining Unique Sleep Disorder Patients";

/* Stack unique IDs from both sources */
data work.sleep_all_ids;
    set work.inp_sleep_unique (keep=ENROLID)
        work.out_sleep_unique (keep=ENROLID);
run;

/* Get final unique patient list */
proc sort data=work.sleep_all_ids nodupkey out=out.asd_sleep_patients_corrected;
    by ENROLID;
run;

PROC PRINTTO;
RUN;

/*****************************************************************************
* STEP 4: CALCULATE AND DISPLAY PREVALENCE
*****************************************************************************/

TITLE1 "Sleep Disorder Prevalence - CORRECTED Results";
TITLE2;

/* Get total ASD patients */
proc sql;
    select count(*) into :total_asd
    from out.asd_confirmed_ids;
quit;

/* Calculate prevalence */
proc sql;
    select count(*) as sleep_patients,
           &total_asd as total_asd_patients,
           (count(*) / &total_asd * 100) as prevalence_percent format=6.2
    from out.asd_sleep_patients_corrected;
quit;

TITLE1;

/* Clean up intermediate files */
proc datasets library=work nolist;
    delete inp_sleep inp_sleep_unique out_sleep out_sleep_unique sleep_all_ids;
quit;

data _null_;
    put "===================================================================";
    put "SLEEP DISORDER ANALYSIS COMPLETE - CORRECTED VERSION!";
    put "===================================================================";
    put "Output file: asd_sleep_patients_corrected";
    put "Using institutional pattern: substr(dx,1,3) in ('F51','G47','G31')";
    put "Prevalence displayed in Results Viewer";
    put "===================================================================";
run;

/*****************************************************************************
* END OF PROGRAM
*****************************************************************************/
