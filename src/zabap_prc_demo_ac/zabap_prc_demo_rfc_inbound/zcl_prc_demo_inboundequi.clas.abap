"! <p class="shorttext synchronized">ABAP-PRC Demo: Receive equipment from other systems</p>
"!
"! The one entry point of the interface. A remote-enabled function module or a
"! web API only passes its data on:
"! <p>DATA(received) = zcl_prc_demo_inboundequi=>receive( i_sender = sender i_equipment = data ).</p>
"! A caller that commits itself, for example an IDoc function module, calls STORE.
"!
"! Every record is stored as it comes, wrong ones included, and gets a processed
"! object in the same commit. Numbers may come with or without leading zeros.
"! The checks run in the process, so the sender does not wait for them and a
"! wrong record can be corrected here instead of being sent again.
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
           tt_equipment TYPE STANDARD TABLE OF ty_equipment WITH EMPTY KEY,
           tt_records   TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.

    "! Stores the records, starts their processing and commits.
    "!
    "! No authorization check of its own: the caller's entry point (function
    "! module, web API) has to check the sender.
    "!
    "! @parameter i_sender         | Name of the sending system
    "! @parameter i_message_number | Number of the message at the sender. A message of this sender that is already stored is confirmed, but not stored again
    "! @parameter i_equipment      | Records as they were sent
    "! @parameter r_received       | ABAP_TRUE: all records are stored. ABAP_FALSE: none is; the sender has to repeat the call
    CLASS-METHODS receive IMPORTING i_sender          TYPE zr_prc_demo_inboundequipment-Sender
                                    i_message_number  TYPE zr_prc_demo_inboundequipment-MessageNumber OPTIONAL
                                    i_equipment       TYPE tt_equipment
                          RETURNING VALUE(r_received) TYPE abap_bool.

    "! Like RECEIVE, but without commit: the commit of the caller stores the
    "! records and starts their processing. No authorization check either.
    "!
    "! @parameter i_sender         | Name of the sending system
    "! @parameter i_message_number | Number of the message, for example of the IDoc. A message of this sender that is already stored is not stored again
    "! @parameter i_equipment      | Records as they were sent
    "! @parameter e_records        | The records of the message, also if they were stored before
    "! @parameter r_stored         | ABAP_FALSE: the records could not be stored
    CLASS-METHODS store IMPORTING i_sender         TYPE zr_prc_demo_inboundequipment-Sender
                                  i_message_number TYPE zr_prc_demo_inboundequipment-MessageNumber OPTIONAL
                                  i_equipment      TYPE tt_equipment
                        EXPORTING e_records        TYPE tt_records
                        RETURNING VALUE(r_stored)  TYPE abap_bool.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_prc_demo_inboundequi IMPLEMENTATION.

  METHOD receive.
    IF store( i_sender         = i_sender
              i_message_number = i_message_number
              i_equipment      = i_equipment ) = abap_false.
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


  METHOD store.
    CLEAR e_records.

    IF i_message_number IS NOT INITIAL.
      SELECT FROM zr_prc_demo_inboundequipment
        FIELDS InboundUUID
        WHERE Sender        = @i_sender
          AND MessageNumber = @i_message_number
        INTO TABLE @e_records.
      IF sy-subrc = 0.
        r_stored = abap_true.
        RETURN.
      ENDIF.
    ENDIF.

    MODIFY ENTITIES OF zr_prc_demo_inboundequipment
           ENTITY InboundEquipment
           CREATE FIELDS ( EquipmentNumber SerialNumber EquipmentCategory SuperordinateEquipment Sender MessageNumber )
           WITH VALUE #( FOR equipment IN i_equipment INDEX INTO index
                         ( %cid                   = |{ index }|
                           EquipmentNumber        = equipment-equipment_number
                           SerialNumber           = equipment-serial_number
                           EquipmentCategory      = equipment-equipment_category
                           SuperordinateEquipment = equipment-superordinate_equipment
                           Sender                 = i_sender
                           MessageNumber          = i_message_number ) )
           MAPPED DATA(mapped)
           FAILED DATA(failed).
    IF failed IS NOT INITIAL.
      RETURN.
    ENDIF.

    e_records = VALUE #( FOR record IN mapped-inboundequipment ( record-InboundUUID ) ).
    r_stored = abap_true.
  ENDMETHOD.

ENDCLASS.
