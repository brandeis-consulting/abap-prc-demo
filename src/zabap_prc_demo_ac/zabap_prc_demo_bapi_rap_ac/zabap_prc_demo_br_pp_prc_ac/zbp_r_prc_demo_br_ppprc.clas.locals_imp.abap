"! Work for the save, collected by the actions. Named like the action that fills it.
"! Keys only. Cleared by the saver's CLEANUP - after every save and after ROLLBACK ENTITIES.
CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES tt_keys TYPE SORTED TABLE OF sysuuid_x16 WITH UNIQUE KEY table_line.
    "! Orders whose process is registered in the save
    CLASS-DATA start_process TYPE tt_keys.
    CLASS-METHODS clear.
ENDCLASS.


CLASS lcl_buffer IMPLEMENTATION.
  METHOD clear.
    CLEAR start_process.
  ENDMETHOD.
ENDCLASS.


"! The latest PRC process per order, and what ABAP-PRC allows for it.
CLASS lcl_process DEFINITION FINAL.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_latest,
             order_uuid TYPE sysuuid_x16,
             uuid       TYPE sysuuid_x16,
             state      TYPE zprc_state,
             "! Can be resumed now by this user
             resumable  TYPE abap_bool,
             "! The user is authorized to resume it
             authorized TYPE abap_bool,
           END OF ty_latest,
           tt_latest TYPE SORTED TABLE OF ty_latest WITH UNIQUE KEY order_uuid.
    TYPES tt_uuids TYPE SORTED TABLE OF sysuuid_x16 WITH UNIQUE KEY table_line.

    CLASS-METHODS latest
      IMPORTING i_order_uuids   TYPE tt_uuids
      RETURNING VALUE(r_latest) TYPE tt_latest.
ENDCLASS.


CLASS lcl_process IMPLEMENTATION.

  METHOD latest.
    CHECK i_order_uuids IS NOT INITIAL.
    SELECT FROM zr_prc_processedobjecttp
      FIELDS ExternalProcessedObjectUUID, Uuid, State, CreatedAt
      FOR ALL ENTRIES IN @i_order_uuids
      WHERE ExternalProcessedObjectUUID = @i_order_uuids-table_line
        AND ProcessName                 = @zcl_prc_demo_br_pp_proc=>co_process_name
      INTO TABLE @DATA(processes).
    SORT processes BY ExternalProcessedObjectUUID ASCENDING CreatedAt DESCENDING.
    DELETE ADJACENT DUPLICATES FROM processes COMPARING ExternalProcessedObjectUUID.
    CHECK processes IS NOT INITIAL.

    GET PERMISSIONS ENTITY zr_prc_processedobjecttp
        FROM VALUE #( FOR p IN processes ( %key-uuid = p-Uuid ) )
        REQUEST VALUE #( %action-resumeProcessing = if_abap_behv=>mk-on )
        RESULT DATA(permissions)
        FAILED DATA(failed)
        REPORTED DATA(reported) ##NEEDED.

    " Only restrictions come back. No entry means allowed - except for a process
    " that could not be checked: it has no entry either, but is in FAILED.
    LOOP AT processes INTO DATA(process).
      DATA(checked)    = xsdbool( NOT line_exists( failed-processedobject[ uuid = process-Uuid ] ) ).
      DATA(permission) = VALUE #( permissions-instances[ uuid = process-Uuid ]-%action-resumeProcessing OPTIONAL ).
      INSERT VALUE #( order_uuid = process-ExternalProcessedObjectUUID
                      uuid       = process-Uuid
                      state      = process-State
                      resumable  = xsdbool( checked = abap_true AND permission = if_abap_behv=>perm-o-enabled )
                      authorized = xsdbool( checked = abap_true AND NOT permission O if_abap_behv=>perm-o-unauthorized )
                    ) INTO TABLE r_latest.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_demoorder DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR DemoOrder RESULT result.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR DemoOrder RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR DemoOrder RESULT result.

    METHODS startprocess FOR MODIFY
      IMPORTING keys FOR ACTION DemoOrder~startProcess RESULT result.

    METHODS resumeprocess FOR MODIFY
      IMPORTING keys FOR ACTION DemoOrder~resumeProcess RESULT result.
ENDCLASS.


CLASS lhc_demoorder IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Who may resume is decided per order, by ABAP-PRC
    result = VALUE #( %create               = if_abap_behv=>auth-allowed
                      %update               = if_abap_behv=>auth-allowed
                      %delete               = if_abap_behv=>auth-allowed
                      %action-startProcess  = if_abap_behv=>auth-allowed
                      %action-resumeProcess = if_abap_behv=>auth-allowed ).
  ENDMETHOD.


  METHOD get_instance_authorizations.
    " The other operations stay initial: allowed
    CHECK requested_authorizations-%action-resumeProcess = if_abap_behv=>mk-on.
    DATA(latest) = lcl_process=>latest( VALUE #( FOR k IN keys ( k-OrderUUID ) ) ).

    " No process at all: not authorized
    result = VALUE #( FOR key IN keys
                      ( %tky                  = key-%tky
                        %action-resumeProcess = COND #( WHEN line_exists( latest[ order_uuid = key-OrderUUID
                                                                                  authorized = abap_true ] )
                                                        THEN if_abap_behv=>auth-allowed
                                                        ELSE if_abap_behv=>auth-unauthorized ) ) ).
  ENDMETHOD.


  METHOD get_instance_features.
    " Start only without an open process. ABAP-PRC decides if the latest one can be resumed.
    " Drafts: the remembered start runs in the save of the same request - active only.
    DATA(latest) = lcl_process=>latest( VALUE #( FOR k IN keys ( k-OrderUUID ) ) ).

    LOOP AT keys INTO DATA(key).
      DATA(process) = VALUE #( latest[ order_uuid = key-OrderUUID ] OPTIONAL ).
      DATA(open)    = xsdbool( process-uuid IS NOT INITIAL
                           AND process-state <> zif_prc_process=>co_finished ).
      DATA(draft)   = xsdbool( key-%is_draft = if_abap_behv=>mk-on ).

      APPEND VALUE #( %tky                  = key-%tky
                      %action-startProcess  = COND #( WHEN draft = abap_true OR open = abap_true
                                                      THEN if_abap_behv=>fc-o-disabled
                                                      ELSE if_abap_behv=>fc-o-enabled )
                      %action-resumeProcess = COND #( WHEN draft = abap_false AND process-resumable = abap_true
                                                      THEN if_abap_behv=>fc-o-enabled
                                                      ELSE if_abap_behv=>fc-o-disabled ) ) TO result.
    ENDLOOP.
  ENDMETHOD.


  METHOD startprocess.
    " Only remembered - the process is registered in the save sequence
    LOOP AT keys INTO DATA(key).
      INSERT key-OrderUUID INTO TABLE lcl_buffer=>start_process.
    ENDLOOP.

    READ ENTITIES OF zr_prc_demo_br_ppprc IN LOCAL MODE
         ENTITY DemoOrder ALL FIELDS WITH CORRESPONDING #( keys )
         RESULT DATA(orders).
    result = VALUE #( FOR order IN orders ( %tky = order-%tky %param = order ) ).

    " One message per instance, bound to its key: the processing runs asynchronously
    LOOP AT orders INTO DATA(started).
      MESSAGE s030(zprc_demo_bapi_rap) WITH started-Description INTO DATA(text) ##NEEDED.
      APPEND VALUE #( %tky = started-%tky
                      %msg = new_message( id       = sy-msgid
                                          number   = sy-msgno
                                          severity = if_abap_behv_message=>severity-success
                                          v1       = sy-msgv1 ) ) TO reported-demoorder.
    ENDLOOP.
  ENDMETHOD.


  METHOD resumeprocess.
    DATA(latest) = lcl_process=>latest( VALUE #( FOR k IN keys ( k-OrderUUID ) ) ).
    DELETE latest WHERE resumable = abap_false.          "#EC CI_SORTSEQ

    " Not PRIVILEGED: ABAP-PRC checks the authorization and the state itself
    MODIFY ENTITIES OF zr_prc_processedobjecttp
           ENTITY ProcessedObject
           EXECUTE resumeProcessing
           FROM VALUE #( FOR l IN latest ( %key-uuid = l-uuid ) )
           FAILED DATA(prc_failed)
           REPORTED DATA(prc_reported).

    READ ENTITIES OF zr_prc_demo_br_ppprc IN LOCAL MODE
         ENTITY DemoOrder ALL FIELDS WITH CORRESPONDING #( keys )
         RESULT DATA(orders).
    result = VALUE #( FOR order IN orders ( %tky = order-%tky %param = order ) ).

    LOOP AT orders INTO DATA(resumed).
      DATA(process) = VALUE #( latest[ order_uuid = resumed-OrderUUID ] OPTIONAL ).
      " The reason of ABAP-PRC, for example that the process is locked
      LOOP AT prc_reported-processedobject INTO DATA(reason) WHERE uuid = process-uuid AND %msg IS BOUND.
        APPEND VALUE #( %tky = resumed-%tky %msg = reason-%msg ) TO reported-demoorder.
      ENDLOOP.

      IF process IS INITIAL OR line_exists( prc_failed-processedobject[ uuid = process-uuid ] ).
        APPEND VALUE #( %tky = resumed-%tky ) TO failed-demoorder.
        CONTINUE.
      ENDIF.
      MESSAGE s031(zprc_demo_bapi_rap) WITH resumed-Description INTO DATA(text) ##NEEDED.
      APPEND VALUE #( %tky = resumed-%tky
                      %msg = new_message( id       = sy-msgid
                                          number   = sy-msgno
                                          severity = if_abap_behv_message=>severity-success
                                          v1       = sy-msgv1 ) ) TO reported-demoorder.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


"! Saver: registers the PRC process. No BAPI here - so no authorization context:
"! the BAPIs run later in the PRC steps, outside the RAP save phase.
CLASS lsc_zr_prc_demo_br_ppprc DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
    METHODS cleanup       REDEFINITION.
ENDCLASS.


CLASS lsc_zr_prc_demo_br_ppprc IMPLEMENTATION.

  METHOD save_modified.
    CHECK lcl_buffer=>start_process IS NOT INITIAL.

    " The description is the readable ID of the processed object in the PRC apps
    READ ENTITIES OF zr_prc_demo_br_ppprc IN LOCAL MODE
         ENTITY DemoOrder FIELDS ( Description )
         WITH VALUE #( FOR uuid IN lcl_buffer=>start_process ( OrderUUID = uuid ) )
         RESULT DATA(orders).

    " No COMMIT here: the RAP commit saves the processed objects and starts bgPF.
    TRY.
        zcl_prc_processing_api=>get_instance( )->create_and_schedule_bgpf(
            VALUE #( FOR order IN orders
                     ( processName         = zcl_prc_demo_br_pp_proc=>co_process_name
                       factoryClassName    = zcl_prc_demo_br_pp_proc=>co_class_name
                       processedObject     = order-Description
                       processedObjectUUID = order-OrderUUID ) ) ).
      CATCH cx_bgmc ##NO_HANDLER.
        " The processed objects are written anyway: they stay in their start
        " state and the retry job processes them later.
    ENDTRY.
  ENDMETHOD.


  METHOD cleanup.
    " After every save and after ROLLBACK ENTITIES (BDEF: and cleanup)
    lcl_buffer=>clear( ).
  ENDMETHOD.

ENDCLASS.
