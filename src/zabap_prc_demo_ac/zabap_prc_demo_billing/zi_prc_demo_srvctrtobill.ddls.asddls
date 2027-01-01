@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Service Contracts to Bill'
@Metadata.allowExtensions: true

// Selection of the billing run: only released contracts, and each of them once.
// Fixed conditions stand here and not in the job, so every caller selects the same contracts.
define view entity ZI_PRC_Demo_SrvCtrToBill
  as select from ZI_PRC_DEMO_ServiceContract as ServiceContract
    left outer to many join zprc_demo_billed as BilledItem on BilledItem.contract_uuid = ServiceContract.UUID
{

  key ServiceContract.UUID as ContractUUID,
      ServiceContract.ServiceContractID,
      ServiceContract.Description,
      ServiceContract.SoldToPartyID,
      ServiceContract.ErrorStatus,

      ServiceContract._SoldToParty,
      ServiceContract._ErrorStatus
}
where ServiceContract.LifecycleStatus = 'D' // Released
  and BilledItem.contract_uuid        is null
