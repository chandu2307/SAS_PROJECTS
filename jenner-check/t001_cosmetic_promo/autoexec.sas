/* cap input rows for the captured run */
options obs=100;

/* --- Per-bundle setup ---
   The script reads three WORK datasets that live in the author's SAS session
   (customer_base, transaction_table_202001, promotion_history). They are not
   in the repo, so we build small mock tables with the exact columns the script
   reads, so its PROC SQL / SURVEYSELECT / FREQ logic runs unmodified. */

data work.customer_base;
   infile datalines dsd truncover;
   input custno gender age income;
   datalines;
1001,0,24,62000
1002,0,27,58000
1003,0,29,75000
1004,0,22,90000
1005,0,31,80000
1006,1,25,64000
1007,0,28,52000
1008,0,26,49000
1009,0,23,71000
1010,0,30,67000
;
run;

data work.transaction_table_202001;
   infile datalines dsd truncover;
   input custno MCC :$4. transaction_date :date9. Transaction_Amount;
   format transaction_date date9.;
   datalines;
1001,5977,05JAN2020,120.50
1001,5977,18JAN2020,80.00
1002,5977,09JAN2020,45.25
1003,5977,21JAN2020,210.75
1004,5977,03JAN2020,150.00
1005,5977,11JAN2020,99.99
1006,5977,14JAN2020,60.00
1007,5977,27JAN2020,133.40
1009,5977,08JAN2020,175.00
1009,5977,29JAN2020,60.00
1010,5411,16JAN2020,42.00
;
run;

data work.promotion_history;
   infile datalines dsd truncover;
   input custno;
   datalines;
1001
1001
1003
1003
1003
1004
1007
1009
1009
1009
1009
1009
;
run;
