@AbapCatalog.viewEnhancementCategory: [ #NONE ]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Error Status Value Help'
@ObjectModel.resultSet.sizeCategory: #XS
 
define view entity ZI_PRC_DEMO_ErrorStatus
  as select from ZI_PRC_DomainValues( p_domain_name: 'ZPRC_DEMO_ERROR_STATUS')
{
      @EndUserText.label: 'Error Status'
  key Value as Value,
      @EndUserText.label: 'Description'
      Text
}
