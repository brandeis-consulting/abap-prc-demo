"! The processed objects of the received records that are not finished
CLASS lcl_process DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_open,
             inbound_uuid TYPE sysuuid_x16,
             uuid         TYPE sysuuid_x16,
           END OF ty_open,
           tt_open  TYPE SORTED TABLE OF ty_open WITH NON-UNIQUE KEY inbound_uuid.
    TYPES tt_uuids TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.

    CLASS-METHODS get_open IMPORTING i_inbound_uuids TYPE tt_uuids
                           RETURNING VALUE(r_open)   TYPE tt_open.
ENDCLASS.


CLASS lcl_process IMPLEMENTATION.

  METHOD get_open.
    CHECK i_inbound_uuids IS NOT INITIAL.
    SELECT FROM zr_prc_processedobjecttp
      FIELDS ExternalProcessedObjectUUID, UUID
      FOR ALL ENTRIES IN @i_inbound_uuids
      WHERE ExternalProcessedObjectUUID = @i_inbound_uuids-table_line
        AND ProcessName                 = @zcl_prc_demo_create_equi_proc=>co_process_name
        AND State                       <> @zif_prc_process=>co_finished
      INTO TABLE @DATA(processes).
    r_open = VALUE #( FOR p IN processes ( inbound_uuid = p-ExternalProcessedObjectUUID uuid = p-UUID ) ).
  ENDMETHOD.

ENDCLASS.


CLASS lhc_inboundequipment DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR InboundEquipment RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR InboundEquipment RESULT result.

    METHODS resumeprocess FOR MODIFY
      IMPORTING keys FOR ACTION InboundEquipment~resumeProcess RESULT result.

    METHODS standardizenumbers FOR DETERMINE ON MODIFY
      IMPORTING keys FOR InboundEquipment~standardizeNumbers.
ENDCLASS.


CLASS lhc_inboundequipment IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Demo data: everybody who may start the app may correct and resume
    result = VALUE #( %create               = if_abap_behv=>auth-allowed
                      %update               = if_abap_behv=>auth-allowed
                      %delete               = if_abap_behv=>auth-allowed
                      %action-Edit          = if_abap_behv=>auth-allowed
                      %action-resumeProcess = if_abap_behv=>auth-allowed ).
  ENDMETHOD.


  METHOD get_instance_features.
    DATA(open) = lcl_process=>get_open( VALUE #( FOR k IN keys ( k-InboundUUID ) ) ).

    LOOP AT keys INTO DATA(key).
      " A finished record is history: a change would no longer reach the process
      DATA(unfinished) = COND #( WHEN line_exists( open[ inbound_uuid = key-InboundUUID ] )
                                 THEN if_abap_behv=>fc-o-enabled
                                 ELSE if_abap_behv=>fc-o-disabled ).
      APPEND VALUE #( %tky                  = key-%tky
                      %update               = unfinished
                      %action-Edit          = unfinished
                      " The steps read the active record: save the correction first
                      %action-resumeProcess = COND #( WHEN key-%is_draft = if_abap_behv=>mk-on
                                                      THEN if_abap_behv=>fc-o-disabled
                                                      ELSE unfinished ) ) TO result.
    ENDLOOP.
  ENDMETHOD.


  METHOD resumeprocess.
    " PRIVILEGED: the authorization was checked at the entry point, by the
    " authorization handler of this BO; ABAP-PRC is secondary logic here
    MODIFY ENTITIES OF zr_prc_processedobjecttp PRIVILEGED
           ENTITY ProcessedObject
           EXECUTE resumeProcessing
           FROM VALUE #( FOR o IN lcl_process=>get_open( VALUE #( FOR k IN keys ( k-InboundUUID ) ) )
                         ( %key-uuid = o-uuid ) )
           FAILED DATA(resume_failed)
           REPORTED DATA(resume_reported) ##NEEDED.

    READ ENTITIES OF zr_prc_demo_inboundequipment IN LOCAL MODE
         ENTITY InboundEquipment ALL FIELDS WITH CORRESPONDING #( keys )
         RESULT DATA(records).
    result = VALUE #( FOR record IN records ( %tky = record-%tky %param = record ) ).

    " The processing runs asynchronously: say that it was started, or that it was not
    LOOP AT records INTO DATA(resumed).
      IF resume_failed IS INITIAL.
        MESSAGE s016(zprc_demo_api_equi) WITH resumed-EquipmentNumber INTO DATA(text) ##NEEDED.
        DATA(severity) = if_abap_behv_message=>severity-success.
      ELSE.
        MESSAGE e017(zprc_demo_api_equi) WITH resumed-EquipmentNumber INTO text ##NEEDED.
        severity = if_abap_behv_message=>severity-error.
        APPEND VALUE #( %tky = resumed-%tky ) TO failed-inboundequipment.
      ENDIF.
      APPEND VALUE #( %tky = resumed-%tky
                      %msg = new_message( id       = sy-msgid
                                          number   = sy-msgno
                                          severity = severity
                                          v1       = sy-msgv1 ) ) TO reported-inboundequipment.
    ENDLOOP.
  ENDMETHOD.


  METHOD standardizenumbers.
    READ ENTITIES OF zr_prc_demo_inboundequipment IN LOCAL MODE
         ENTITY InboundEquipment
         FIELDS ( EquipmentNumber SerialNumber EquipmentCategory SuperordinateEquipment )
         WITH CORRESPONDING #( keys )
         RESULT DATA(records).

    DATA changed TYPE TABLE FOR UPDATE zr_prc_demo_inboundequipment.
    LOOP AT records INTO DATA(record).
      DATA(received) = record.
      " Adds leading zeros to a number that has only digits; keeps everything else
      record-EquipmentNumber        = |{ record-EquipmentNumber ALPHA = IN }|.
      record-SerialNumber           = |{ record-SerialNumber ALPHA = IN }|.
      record-EquipmentCategory      = |{ record-EquipmentCategory ALPHA = IN }|.
      record-SuperordinateEquipment = |{ record-SuperordinateEquipment ALPHA = IN }|.
      " Only what has changed: the update triggers this determination again
      IF record <> received.
        APPEND CORRESPONDING #( record ) TO changed.
      ENDIF.
    ENDLOOP.
    CHECK changed IS NOT INITIAL.

    MODIFY ENTITIES OF zr_prc_demo_inboundequipment IN LOCAL MODE
           ENTITY InboundEquipment
           UPDATE FIELDS ( EquipmentNumber SerialNumber EquipmentCategory SuperordinateEquipment )
           WITH changed.
  ENDMETHOD.

ENDCLASS.


"! Saver: registers the processed objects of the received records
CLASS lsc_zr_prc_demo_inboundequipme DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_zr_prc_demo_inboundequipme IMPLEMENTATION.

  METHOD save_modified.
    CHECK create-inboundequipment IS NOT INITIAL.

    " No COMMIT here: the commit of RAP writes the records and their processed
    " objects together and starts the processing. The payload stays empty: the
    " steps read the record, so a correction reaches them.
    TRY.
        zcl_prc_processing_api=>get_instance( )->create_and_schedule_bgpf(
            VALUE #( FOR record IN create-inboundequipment
                     ( processName         = zcl_prc_demo_create_equi_proc=>co_process_name
                       factoryClassName    = zcl_prc_demo_create_equi_proc=>co_class_name
                       processedObject     = record-EquipmentNumber
                       processedObjectUUID = record-InboundUUID ) ) ).
      CATCH cx_bgmc ##NO_HANDLER.
        " The processed objects are written anyway: they stay in their start
        " state and the retry job processes them later.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
