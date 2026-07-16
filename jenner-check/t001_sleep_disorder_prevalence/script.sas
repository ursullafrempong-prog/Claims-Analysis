/*****************************************************************************
* Program: Sleep Disorder Analysis - CORRECTED (Institutional Pattern)
* Original author: Ursulla
* Adapted for Jenner compatibility bundle: LIBNAME "out" pointed at a
* Penn State Health network share (\\main.vast.pennstatehealth.net\...) and
* three institutional claims datasets (inp_all_claims_asd, out_all_claims_asd,
* asd_confirmed_ids) that only exist on that internal system. Those are
* replaced below with small mock claims datasets shaped like the real ones
* (ENROLID + dx1-dx15 for inpatient, ENROLID + dx1-dx4 for outpatient), built
* with DATALINES. The PROC PRINTTO redirect to a UNC log path is dropped
* since it isn't portable, but the substr(dx,1,3) matching logic, the
* institutional insomnia_dx code list (F51/G47/G31), the inpatient/outpatient
* processing steps, the unique-patient dedup, and the prevalence calculation
* are all unmodified from the original program.
*****************************************************************************/

OPTIONS COMPRESS=YES;

/* Mock inpatient claims: ENROLID + dx1-dx15, shaped like out.inp_all_claims_asd */
data work.inp_all_claims_asd;
    length ENROLID 8 dx1-dx15 $5;
    input ENROLID dx1 dx2 dx3 dx4;
    array dxr[15] dx1-dx15;
    do i = 5 to 15;
        dxr[i] = '';
    end;
    drop i;
    datalines;
1001 F511 R51 . .
1002 J209 J45 . .
1003 G4700 M25 . .
1004 M545 R42 . .
1005 G319 F419 . .
1006 J45 R05 . .
1007 F5101 Z00 . .
1008 R51 M79 . .
1009 G470 F32 . .
1010 K219 M545 . .
;
run;

/* Mock outpatient claims: ENROLID + dx1-dx4, shaped like out.out_all_claims_asd */
data work.out_all_claims_asd;
    length ENROLID 8 dx1-dx4 $5;
    input ENROLID dx1 dx2 dx3 dx4;
    datalines;
1011 F519 Z71 . .
1012 M25 R05 . .
1013 G4733 F419 . .
1002 J45 R05 . .
1014 R51 M79 . .
1015 F329 R51 . .
1016 G311 M545 . .
1017 K219 J209 . .
1005 G319 F419 . .
1018 M545 Z00 . .
;
run;

/* Mock confirmed-ASD cohort roster, shaped like out.asd_confirmed_ids */
data work.asd_confirmed_ids;
    length ENROLID 8;
    input ENROLID;
    datalines;
1001
1002
1003
1004
1005
1006
1007
1008
1009
1010
1011
1012
1013
1014
1015
1016
1017
1018
1019
1020
;
run;

TITLE1 "Sleep Disorder Analysis - Corrected Using Institutional Pattern";

/* Define sleep disorder codes - same as other students */
%let insomnia_dx = 'F51','G47','G31';

/*****************************************************************************
* STEP 1: SEARCH INPATIENT CLAIMS FOR SLEEP DISORDERS
*****************************************************************************/

TITLE2 "Step 1: Processing Inpatient Claims";

data work.inp_sleep;
    set work.inp_all_claims_asd;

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
    set work.out_all_claims_asd;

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
proc sort data=work.sleep_all_ids nodupkey out=work.asd_sleep_patients_corrected;
    by ENROLID;
run;

/*****************************************************************************
* STEP 4: CALCULATE AND DISPLAY PREVALENCE
*****************************************************************************/

TITLE1 "Sleep Disorder Prevalence - CORRECTED Results";
TITLE2;

/* Get total ASD patients */
proc sql;
    select count(*) into :total_asd
    from work.asd_confirmed_ids;
quit;

/* Calculate prevalence */
proc sql;
    select count(*) as sleep_patients,
           &total_asd as total_asd_patients,
           (count(*) / &total_asd * 100) as prevalence_percent format=6.2
    from work.asd_sleep_patients_corrected;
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
