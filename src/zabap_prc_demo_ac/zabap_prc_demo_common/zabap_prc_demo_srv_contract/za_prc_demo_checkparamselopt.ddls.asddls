@EndUserText.label: 'Parameter to initiate the check run'
define root abstract entity ZA_PRC_DEMO_CheckParamSelOpt
{
  // Filter values of the list report as JSON (select options of the job)
  @UI.hidden
  selectOptions : abap.string(10000);
}
