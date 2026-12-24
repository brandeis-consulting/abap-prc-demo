"! <p class="shorttext synchronized">ABAP-PRC Demo: Receive equipment from other systems</p>
"!
"! The one entry point of the interface. A remote-enabled function module or a
"! web API only passes its data on:
"! <p>DATA(received) = zcl_prc_demo_inboundequi=>receive( equipment ).</p>
"!
"! Every record is stored as it comes, wrong ones included, and gets a processed
"! object in the same commit. Numbers may come with or without leading zeros. The checks run in the process, so the sender does
"! not wait for them and a wrong record can be corrected here instead of being
"! sent again.
CLASS zcl_prc_demo_inboundequi DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES: BEGIN OF ty_equipment,
             equipment_number        TYPE zr_prc_demo_inboundequipment-EquipmentNumber,
             serial_number           TYPE zr_prc_demo_inboundequipment-SerialNumber,
             equipment_category      TYPE zr_prc_demo_inboundequipment-EquipmentCategory,
             superordinate_equipment TYPE zr_prc_demo_inboundequipment-SuperordinateEquipment,
           END OF ty_equipment,
           tt_equipment TYPE STANDARD TABLE OF ty_equipment WITH EMPTY KEY.

    "! Stores the records, starts their processing and commits.
    "!
    "! No authorization check of its own: the caller's entry point (function
    "! module, web API) has to check the sender.
    "!
    "! @parameter i_sender    | Name of the sending system
    "! @parameter i_equipment | Records as they were sent
    "! @parameter r_received  | ABAP_TRUE: all records are stored. ABAP_FALSE: none is; the sender has to repeat the call
    CLASS-METHODS receive IMPORTING i_sender          TYPE zr_prc_demo_inboundequipment-Sender
                                    i_equipment       TYPE tt_equipment
                          RETURNING VALUE(r_received) TYPE abap_bool.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_prc_demo_inboundequi IMPLEMENTATION.

  METHOD receive.
    MODIFY ENTITIES OF zr_prc_demo_inboundequipment
           ENTITY InboundEquipment
           CREATE FIELDS ( EquipmentNumber SerialNumber EquipmentCategory SuperordinateEquipment Sender )
           WITH VALUE #( FOR equipment IN i_equipment INDEX INTO index
                         ( %cid                   = |{ index }|
                           EquipmentNumber        = equipment-equipment_number
                           SerialNumber           = equipment-serial_number
                           EquipmentCategory      = equipment-equipment_category
                           SuperordinateEquipment = equipment-superordinate_equipment
                           Sender                 = i_sender ) )
           FAILED DATA(failed).
    IF failed IS NOT INITIAL.
      ROLLBACK ENTITIES.
      RETURN.
    ENDIF.

    COMMIT ENTITIES RESPONSE OF zr_prc_demo_inboundequipment
           FAILED DATA(commit_failed).
    IF commit_failed IS NOT INITIAL.
      ROLLBACK ENTITIES.
      RETURN.
    ENDIF.
    r_received = abap_true.
  ENDMETHOD.

ENDCLASS.
