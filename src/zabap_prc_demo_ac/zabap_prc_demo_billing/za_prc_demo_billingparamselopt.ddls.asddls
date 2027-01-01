@EndUserText.label: 'Parameters of the Billing Run'
define root abstract entity ZA_PRC_Demo_BillingParamSelOpt
{
  // Filter values of the list report as JSON (select options of the job)
  @UI.hidden
  selectOptions : abap.string(10000);

  // Proposed like in the job: ZCL_PRC_DEMO_BILLING_JOB=>CO_DEFAULT_APPROVAL_LIMIT
  @EndUserText.label: 'Approval Limit (Total per Contract)'
  @UI.defaultValue: '1500'
  ApprovalLimit : abap.int4;
}
