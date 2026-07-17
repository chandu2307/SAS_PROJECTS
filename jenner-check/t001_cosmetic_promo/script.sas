**************************;
* Main SAS CODE          *;
**************************;

/* outputdir rewritten from the author's SAS-Studio path to a relative dir
   so the ODS/filename targets resolve in an isolated run */
%let outputdir = ./output;

filename F_O_1 clear;
filename F_O_1 "&outputdir./Campaign_Group.csv";
filename F_O_2 "&outputdir./Final_Summary_Report.xls";

/* (The author's session-cleanup PROC DATASETS "delete _all_ / memtype=view"
   is a no-op in a fresh isolated run -- there are no pre-existing views to
   clear -- so it is omitted here; the pipeline below is unchanged.) */


/* Step-1 */
/* Fetch the Required Data Eligible for PROMO CODES */
proc sql;
	create table Eligible_Customers as
	select
		customer_data.custno,
		customer_data.gender,
		customer_data.age,
		transaction_data.MCC,
		transaction_data.transaction_date,
		sum(transaction_data.Transaction_Amount) as total_spend,
		count(distinct customer_data.custno) as no_of_transactions
	from
		work.customer_base customer_data
			inner join
		work.transaction_table_202001 transaction_data
	on
		customer_data.custno = transaction_data.custno
	where
		customer_data.gender = 0 and
		customer_data.age < 30 and
		customer_data.income > 50000 and
		transaction_data.MCC = '5977'
	group by customer_data.custno;
quit;

/* logging for reference */
proc print data = Eligible_Customers;
run;

/* Step-2 Campaign Control Group */

proc surveyselect data = work.Eligible_customers
	out = work.Campaign_Control_Group /* Output DATASET */
	method = srs /* Simple Random Sampling */
	samprate=0.3 /* 10% data */
	seed=%sysfunc(today()) /* based on current date */
	outall /* Include all Target and not targetted data */;
run;

/* logging for reference */
proc print data = work.Campaign_Control_Group;
run;

/* Create a view for Campaign Group */
proc sql;
	create view work.Campaign_Group as
	select
		*,
		case
			when selected = 1 then 'Target'
			else 'Control'
		end as group
	from
		work.Campaign_Control_Group;
quit;

/* logging for reference */

ods csv file = "Campaign_Group.csv";  /* fileref F_O_1 rewritten to a quoted path for the isolated run */
	proc print data = work.Campaign_Group noobs nosumlabel;
		where group = 'Target';
	run;
ods csv close;


proc sql;
	create view post_promotion_data as
	select
		custno,
		count(*) as no_of_promo_codes
	from
		work.promotion_history
	group by custno;
quit;

/* Evaluate Post Promotion  */
proc freq data=post_promotion_data;
	table no_of_promo_codes;
run;



proc sql;
	create view send_promo_codes as
	select
		campaign_data.*
	from
		work.Campaign_Group campaign_data
			inner join
		work.post_promotion_data promo_data
			on
		campaign_data.custno = promo_data.custno
	where
		promo_data.no_of_promo_codes < 5 and
		campaign_data.group = 'Target';
quit;


/* Calculate Rebate for eligibile customers */


proc sql;
	create view final_rebate_data as
	select
		send_promo_codes_data.*,
		case
			when total_spend > 100 then total_spend * 0.05
		end as rebate_amount
	from
		send_promo_codes send_promo_codes_data;
quit;

/* Final Summary report Inlcudes all the reports at one place */

ods excel file = "Final_Summary_Report.xlsx" options(sheet_name = 'none');  /* fileref F_O_2 rewritten to a quoted path for the isolated run */

	/* Campaign Groups Sheet */
	ods excel options(sheet_name = 'Campaign_Groups');
	proc print data = work.Campaign_Group noobs nosumlabel;
		where group = 'Target';
	run;

	/* Evaluate Promotion Data */
	ods excel options(sheet_name = 'Freq_Promo_Codes');
	proc freq data=post_promotion_data;
		table no_of_promo_codes;
	run;

	ods excel options(sheet_name = 'Eligible_For_Promo_Codes');
	proc print data = send_promo_codes noobs;
		var custno gender age;
	run;


	ods excel options(sheet_name = 'Final_Rebate_Details');
	proc print data=final_rebate_data noobs;
		var custno total_spend rebate_amount;
	run;
ods excel close;
