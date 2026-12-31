"! The processed objects of the received records, and what ABAP-PRC allows for them
CLASS lcl_process DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_process,
             inbound_uuid TYPE sysuuid_x16,
             uuid         TYPE sysuuid_x16,
             finished     TYPE abap_bool,
             "! Can be resumed now by this user
             resumable    TYPE abap_bool,
             "! The user is authorized to resume it
             authorized   TYPE abap_bool,
           END OF ty_process,
           tt_processes TYPE STANDARD TABLE OF ty_process WITH EMPTY KEY.
    TYPES tt_uuids TYPE STANDARD TABLE OF sysuuid_x16 WITH EMPTY KEY.

    CLASS-METHODS get IMPORTING i_inbound_uuids    TYPE tt_uuids
                      RETURNING VALUE(r_processes) TYPE tt_processes.
ENDCLASS.


CLASS lcl_process IMPLEMENTATION.

  METHOD get.
    CHECK i_inbound_uuids IS NOT INITIAL.
    SELECT FROM zr_prc_processedobjecttp
      FIELDS ExternalProcessedObjectUUID, UUID, State
      FOR ALL ENTRIES IN @i_inbound_uuids
      WHERE ExternalProcessedObjectUUID = @i_inbound_uuids-table_line
        AND ProcessName                 = @zcl_prc_demo_create_equi_proc=>co_process_name
      INTO TABLE @DATA(objects).
    CHECK objects IS NOT INITIAL.

    GET PERMISSIONS ENTITY zr_prc_processedobjecttp
        FROM VALUE #( FOR o IN objects ( %key-uuid = o-UUID ) )
        REQUEST VALUE #( %action-resumeProcessing = if_abap_behv=>mk-on )
        RESULT DATA(permissions)
        FAILED DATA(failed)
        REPORTED DATA(reported) ##NEEDED.

    " Only restrictions come back. No entry means allowed - except for an object
    " that could not be checked: it has no entry either, but is in FAILED.
    LOOP AT objects INTO DATA(object).
      DATA(checked)    = xsdbool( NOT line_exists( failed-processedobject[ uuid = object-UUID ] ) ).
      DATA(permission) = VALUE #( permissions-instances[ uuid = object-UUID ]-%action-resumeProcessing OPTIONAL ).
      APPEND VALUE #( inbound_uuid = object-ExternalProcessedObjectUUID
                      uuid         = object-UUID
                      finished     = xsdbool( object-State = zif_prc_process=>co_finished )
                      resumable    = xsdbool( checked = abap_true AND permission = if_abap_behv=>perm-o-enabled )
                      authorized   = xsdbool( checked = abap_true AND NOT permission O if_abap_behv=>perm-o-unauthorized )
                    ) TO r_processes.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_inboundequipment DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR InboundEquipment RESULT result.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR InboundEquipment RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR InboundEquipment RESULT result.

    METHODS resumeprocess FOR MODIFY
      IMPORTING keys FOR ACTION InboundEquipment~resumeProcess RESULT result.

    METHODS standardizenumbers FOR DETERMINE ON MODIFY
      IMPORTING keys FOR InboundEquipment~standardizeNumbers.
ENDCLASS.


CLASS lhc_inboundequipment IMPLEMENTATION.

  METHOD get_global_authorizations.
    " No check of its own: everybody who may start the app may correct. Who may
    " resume is decided per record, by ABAP-PRC.
    result = VALUE #( %create               = if_abap_behv=>auth-allowed
                      %update               = if_abap_behv=>auth-allowed
                      %delete               = if_abap_behv=>auth-allowed
                      %action-Edit          = if_abap_behv=>auth-allowed
                      %action-resumeProcess = if_abap_behv=>auth-allowed ).
  ENDMETHOD.


  METHOD get_instance_authorizations.
    " The other operations stay initial: allowed
    CHECK requested_authorizations-%action-resumeProcess = if_abap_behv=>mk-on.
    DATA(processes) = lcl_process=>get( VALUE #( FOR k IN keys ( k-InboundUUID ) ) ).

    " Authorized for one processed object is enough. None at all: not authorized.
    result = VALUE #( FOR key IN keys
                      ( %tky                  = key-%tky
                        %action-resumeProcess = COND #( WHEN line_exists( processes[ inbound_uuid = key-InboundUUID
                                                                                     authorized   = abap_true ] )
                                                        THEN if_abap_behv=>auth-allowed
                                                        ELSE if_abap_behv=>auth-unauthorized ) ) ).
  ENDMETHOD.


  METHOD get_instance_features.
    DATA(processes) = lcl_process=>get( VALUE #( FOR k IN keys ( k-InboundUUID ) ) ).

    LOOP AT keys INTO DATA(key).
      " A finished record is history: a change would no longer reach the process
      DATA(unfinished) = COND #( WHEN line_exists( processes[ inbound_uuid = key-InboundUUID
                                                              finished     = abap_false ] )
                                 THEN if_abap_behv=>fc-o-enabled
                                 ELSE if_abap_behv=>fc-o-disabled ).
      APPEND VALUE #( %tky                  = key-%tky
                      %update               = unfinished
                      %action-Edit          = unfinished
                      " ABAP-PRC decides. Own rule on top: the steps read the active
                      " record, so save the correction first.
                      %action-resumeProcess = COND #( WHEN key-%is_draft = if_abap_behv=>mk-off
                                                       AND line_exists( processes[ inbound_uuid = key-InboundUUID
                                                                                   resumable    = abap_true ] )
                                                      THEN if_abap_behv=>fc-o-enabled
                                                      ELSE if_abap_behv=>fc-o-disabled ) ) TO result.
    ENDLOOP.
  ENDMETHOD.


  METHOD resumeprocess.
    DATA(processes) = lcl_process=>get( VALUE #( FOR k IN keys ( k-InboundUUID ) ) ).
    DELETE processes WHERE resumable = abap_false.

    " Not PRIVILEGED: ABAP-PRC checks the authorization and the state itself
    MODIFY ENTITIES OF zr_prc_processedobjecttp
           ENTITY ProcessedObject
           EXECUTE resumeProcessing
           FROM VALUE #( FOR p IN processes ( %key-uuid = p-uuid ) )
           FAILED DATA(prc_failed)
           REPORTED DATA(prc_reported).

    READ ENTITIES OF zr_prc_demo_inboundequipment IN LOCAL MODE
         ENTITY InboundEquipment ALL FIELDS WITH CORRESPONDING #( keys )
         RESULT DATA(records).
    result = VALUE #( FOR record IN records ( %tky = record-%tky %param = record ) ).

    " The processing runs asynchronously: say that it was started, or that it was not
    LOOP AT records INTO DATA(resumed).
      DATA(started) = abap_false.
      LOOP AT processes INTO DATA(process) WHERE inbound_uuid = resumed-InboundUUID.
        IF NOT line_exists( prc_failed-processedobject[ uuid = process-uuid ] ).
          started = abap_true.
        ENDIF.
        " The reason of ABAP-PRC, for example that the object is locked
        LOOP AT prc_reported-processedobject INTO DATA(reason) WHERE uuid = process-uuid AND %msg IS BOUND.
          APPEND VALUE #( %tky = resumed-%tky %msg = reason-%msg ) TO reported-inboundequipment.
        ENDLOOP.
      ENDLOOP.

      IF started = abap_true.
        APPEND VALUE #( %tky = resumed-%tky
                        %msg = new_message( id       = 'ZPRC_DEMO_API_EQUI'
                                            number   = '016'
                                            severity = if_abap_behv_message=>severity-success
                                            v1       = resumed-EquipmentNumber ) ) TO reported-inboundequipment.
      ELSE.
        APPEND VALUE #( %tky = resumed-%tky ) TO failed-inboundequipment.
        APPEND VALUE #( %tky = resumed-%tky
                        %msg = new_message( id       = 'ZPRC_DEMO_API_EQUI'
                                            number   = '017'
                                            severity = if_abap_behv_message=>severity-error
                                            v1       = resumed-EquipmentNumber ) ) TO reported-inboundequipment.
      ENDIF.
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
