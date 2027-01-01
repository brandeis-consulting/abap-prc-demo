@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Service Contracts to Bill'
@Metadata.allowExtensions: true

// Read only. The billing run selects from the same view, so the list shows what the run bills.
define root view entity ZR_PRC_Demo_SrvCtrToBill
  as select from ZI_PRC_Demo_SrvCtrToBill as ServiceContractToBill
{

  key ContractUUID,

      ServiceContractID,
      Description,
      SoldToPartyID,
      ErrorStatus,
      case ErrorStatus when 'E' then 1 else 3 end as ErrorStatusCriticality,

      _SoldToParty,
      _ErrorStatus
}
