@EndUserText.label: 'Parameter to initiate the run'
define root abstract entity ZA_PRC_DEMO_AdjustParamSelOpt
{
  @UI.hidden
  selectOptions: abap.string(10000);
  
  @EndUserText.label: 'Equipment Category'
  @Consumption.valueHelpDefinition: [{ entity.name: 'ZC_PRC_DEMO_EquipmentCategory', entity.element: 'Identifier', useForValidation: true }] 
  EquipmentCategory: abap.char(10);
  
  @EndUserText.label: 'Service'
  @Consumption.valueHelpDefinition: [{ entity.name: 'ZC_PRC_DEMO_Material', entity.element: 'Identifier', useForValidation: true }] 
  Material: abap.char(10);
  
  // Integer: for an empty decimal field some UI5 versions send null, which the service rejects
  @EndUserText.label: 'Discount (in %)'
  DiscountInPercent: abap.int4;

  // Simulation run: the contracts are processed, nothing is saved
  @EndUserText.label: 'Simulation'
  Simulation: abap_boolean;
  
}
