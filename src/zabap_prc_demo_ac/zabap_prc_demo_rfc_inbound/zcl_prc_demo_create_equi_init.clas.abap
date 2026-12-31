"! <p class="shorttext synchronized">ABAP-PRC Demo: Initialize inbound equipment (F9)</p>
"!
"! Classrun: deletes the received records and their processed objects and
"! simulates the sender by a direct call of the entry point, without RFC.
"! Four of the eight records have an error that a correction in the app heals.
"! The equipment and categories come from ZCL_PRC_DEMO_COMMON_INIT.
CLASS zcl_prc_demo_create_equi_init DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

    "! @parameter r_received | ABAP_TRUE: the records are stored
    CLASS-METHODS initialize RETURNING VALUE(r_received) TYPE abap_bool.

    "! Deletes the records of one sender and their processed objects
    "!
    "! @parameter i_sender | Name of the sending system
    CLASS-METHODS delete_records IMPORTING i_sender TYPE zr_prc_demo_inboundequipment-Sender.

  PROTECTED SECTION.
  PRIVATE SECTION.
    CLASS-METHODS delete_data.
    CLASS-METHODS get_equipment RETURNING VALUE(r_equipment) TYPE zcl_prc_demo_inboundequi=>tt_equipment.
ENDCLASS.



CLASS zcl_prc_demo_create_equi_init IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    IF initialize( ).
      out->write( |Inbound equipment received { cl_abap_context_info=>get_system_time( ) }| ).
    ELSE.
      out->write( |Inbound equipment could not be stored| ).
    ENDIF.
  ENDMETHOD.


  METHOD initialize.
    delete_data( ).
    " No mailAddress is passed on: the demo sends no error notification
    r_received = zcl_prc_demo_inboundequi=>receive( i_sender    = 'WORKSHOP'
                                                     i_equipment = get_equipment( ) ).
  ENDMETHOD.


  METHOD delete_records.
    " Technical cleanup of the demo data of this sender: no authorization checks
    SELECT FROM zr_prc_demo_inboundequipment
      FIELDS InboundUUID
      WHERE Sender = @i_sender
      INTO TABLE @DATA(records).
    IF records IS INITIAL.
      RETURN.
    ENDIF.

    SELECT FROM zr_prc_processedobjecttp WITH PRIVILEGED ACCESS
      FIELDS UUID
      FOR ALL ENTRIES IN @records
      WHERE ExternalProcessedObjectUUID = @records-InboundUUID
        AND ProcessName                 = @zcl_prc_demo_create_equi_proc=>co_process_name
      INTO TABLE @DATA(processed).

    MODIFY ENTITIES OF zr_prc_processedobjecttp PRIVILEGED
           ENTITY ProcessedObject
           DELETE FROM VALUE #( FOR p IN processed ( %key-uuid = p-UUID ) ).
    MODIFY ENTITIES OF zr_prc_demo_inboundequipment
           ENTITY InboundEquipment
           DELETE FROM VALUE #( FOR r IN records ( %key-InboundUUID = r-InboundUUID ) ).
    COMMIT ENTITIES.
  ENDMETHOD.


  METHOD delete_data.
    " Technical cleanup of the demo data: no authorization checks
    SELECT Uuid FROM ZR_PRC_ProcessedObjectTP WITH PRIVILEGED ACCESS
      WHERE ProcessName = @zcl_prc_demo_create_equi_proc=>co_process_name
      INTO TABLE @DATA(processed).

    MODIFY ENTITIES OF ZR_PRC_ProcessedObjectTP PRIVILEGED
           ENTITY ProcessedObject
           DELETE FROM VALUE #( FOR p IN processed ( %key-uuid = p-uuid ) ).

    " The records and drafts are recreated completely
    DELETE FROM zprc_demo_eqin.                        "#EC CI_NOWHERE
    DELETE FROM zprc_demo_eqin_d.                       "#EC CI_NOWHERE
    COMMIT ENTITIES.
  ENDMETHOD.


  METHOD get_equipment.
    r_equipment = VALUE #(
        " Superordinate equipment without leading zeros, as other systems may send it
        ( equipment_number = 'INB0000001' serial_number = 'SN-1001' equipment_category = 'EQC0000001' superordinate_equipment = '1' )
        ( equipment_number = 'INB0000002' serial_number = 'SN-1002' equipment_category = 'EQC0000002' )
        " Serial number missing
        ( equipment_number = 'INB0000003' serial_number = ''        equipment_category = 'EQC0000001' )
        " Category unknown
        ( equipment_number = 'INB0000004' serial_number = 'SN-1004' equipment_category = 'EQC0000099' )
        " Serial number of INB0000001 again
        ( equipment_number = 'INB0000005' serial_number = 'SN-1001' equipment_category = 'EQC0000003' )
        " Superordinate equipment unknown
        ( equipment_number = 'INB0000006' serial_number = 'SN-1006' equipment_category = 'EQC0000002' superordinate_equipment = '0000099999' )
        ( equipment_number = 'INB0000007' serial_number = 'SN-1007' equipment_category = 'EQC0000003' superordinate_equipment = '0000000002' )
        ( equipment_number = 'INB0000008' serial_number = 'SN-1008' equipment_category = 'EQC0000001' ) ).
  ENDMETHOD.

ENDCLASS.
