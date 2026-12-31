@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Inbound Equipment'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_PRC_DEMO_InboundEquipment
  provider contract transactional_query
  as projection on ZR_PRC_DEMO_InboundEquipment
{
  key InboundUUID,

      @Search.defaultSearchElement: true
      EquipmentNumber,

      @Search.defaultSearchElement: true
      SerialNumber,

      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZC_PRC_DEMO_EquipmentCategory', element: 'Identifier' } } ]
      @ObjectModel.text.element: [ 'EquipmentCategoryText' ]
      EquipmentCategory,
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      _EquipmentCategory.Description as EquipmentCategoryText,

      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZI_PRC_DEMO_EquipmentVH', element: 'Identifier' } } ]
      SuperordinateEquipment,

      @Search.defaultSearchElement: true
      Sender,

      @Search.defaultSearchElement: true
      MessageNumber,

      // Process, state and latest message of the processed object, read with the authorization of the user
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_PRC_DEMO_INBOUNDEQUI_STATE'
      @ObjectModel.text.element: [ 'ProcessNameText' ]
      @UI.textArrangement: #TEXT_FIRST
      virtual ProcessName        : zprc_process_name,
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_PRC_DEMO_INBOUNDEQUI_STATE'
      virtual ProcessNameText    : abap.char(60),
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_PRC_DEMO_INBOUNDEQUI_STATE'
      @ObjectModel.text.element: [ 'ProcessStateText' ]
      @UI.textArrangement: #TEXT_FIRST
      virtual ProcessState       : zprc_state,
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_PRC_DEMO_INBOUNDEQUI_STATE'
      virtual ProcessStateText   : abap.char(60),
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_PRC_DEMO_INBOUNDEQUI_STATE'
      virtual ProcessMessage     : zprc_message_text,
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_PRC_DEMO_INBOUNDEQUI_STATE'
      virtual ProcessCriticality : abap.int1,

      LocalCreatedBy,
      LocalCreatedAt,
      LocalLastChangedBy,
      LocalLastChangedAt,
      LastChangedAt,

      // Processed object with steps and messages (object page)
      _ProcessedObject : redirected to ZC_PRC_ProcessedObject
}
