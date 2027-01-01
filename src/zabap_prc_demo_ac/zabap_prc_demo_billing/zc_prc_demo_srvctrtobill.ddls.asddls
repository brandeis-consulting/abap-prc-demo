@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Service Contracts to Bill'
@Metadata.allowExtensions: true

// Without a search field: the run gets the filter values of the list, a search term would not reach it.
define root view entity ZC_PRC_Demo_SrvCtrToBill
  provider contract transactional_query
  as projection on ZR_PRC_Demo_SrvCtrToBill as ServiceContractToBill
{

  key ContractUUID,

      // Filter fields are named like the selections of the job: ZCL_PRC_DEMO_BILLING_JOB=>CO_PARAMETER
      @ObjectModel.text.element: [ 'Description' ]
      ServiceContractID as S_CTR,

      // Not a selection of the job, so not a filter either
      @Consumption.filter.hidden: true
      Description,

      SoldToPartyID     as S_SOLD,

      @Consumption.filter.hidden: true
      ErrorStatus,

      @Consumption.filter.hidden: true
      ErrorStatusCriticality,

      _SoldToParty,
      _ErrorStatus
}
