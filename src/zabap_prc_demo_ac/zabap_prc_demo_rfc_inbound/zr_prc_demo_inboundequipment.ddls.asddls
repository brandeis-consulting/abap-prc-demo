@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Inbound Equipment'
define root view entity ZR_PRC_DEMO_InboundEquipment
  as select from zprc_demo_eqin
  association [0..1] to ZC_PRC_DEMO_EquipmentCategory as _EquipmentCategory on  $projection.EquipmentCategory = _EquipmentCategory.Identifier
  // The processed object of this record - shown with the UI annotations of ABAP-PRC
  association [0..*] to ZR_PRC_ProcessedObjectTP      as _ProcessedObject   on  $projection.InboundUUID      = _ProcessedObject.ExternalProcessedObjectUUID
                                                                            and _ProcessedObject.ProcessName = 'DEMO_EQUI_TRANSITION'
{
  key inbound_uuid            as InboundUUID,
      // Conversion exit ALPHA: services show the numbers without leading zeros and accept both forms
      cast( equipment_id as zprc_demo_equipment_number preserving type ) as EquipmentNumber,
      cast( serial_number as zprc_demo_serial_number preserving type ) as SerialNumber,
      equipment_category_id   as EquipmentCategory,
      cast( superordinate_equi_id as zprc_demo_equipment_number preserving type ) as SuperordinateEquipment,
      sender                  as Sender,
      // Number of the message that brought the record, for example of the IDoc
      message_number          as MessageNumber,
      @Semantics.user.createdBy: true
      local_created_by        as LocalCreatedBy,
      @Semantics.systemDateTime.createdAt: true
      local_created_at        as LocalCreatedAt,
      @Semantics.user.localInstanceLastChangedBy: true
      local_last_changed_by   as LocalLastChangedBy,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at   as LocalLastChangedAt,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at         as LastChangedAt,
      _EquipmentCategory,
      _ProcessedObject
}
