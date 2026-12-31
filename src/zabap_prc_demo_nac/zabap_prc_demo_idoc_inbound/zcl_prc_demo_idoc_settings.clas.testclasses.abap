CLASS ltc_settings DEFINITION DEFERRED.
CLASS zcl_prc_demo_idoc_settings DEFINITION LOCAL FRIENDS ltc_settings.

"! Settings in memory
CLASS ltd_access DEFINITION FINAL FOR TESTING.

  PUBLIC SECTION.
    INTERFACES lif_access.

    TYPES: BEGIN OF ty_row,
             id     TYPE i,
             values TYPE string,
           END OF ty_row.

    DATA rows         TYPE STANDARD TABLE OF ty_row WITH EMPTY KEY.
    DATA calls        TYPE STANDARD TABLE OF i WITH EMPTY KEY.
    DATA own_sessions TYPE i.
    DATA client       TYPE lif_access=>ty_client.
    DATA open_requests TYPE zcl_prc_demo_idoc_settings=>ty_requests.
    DATA missing      TYPE string.
    DATA used_by_others TYPE i.
    "! The maintenance of this setting reports no error, but writes nothing
    DATA silent_error TYPE i.
ENDCLASS.


CLASS ltd_access IMPLEMENTATION.

  METHOD lif_access~get_client.
    r_client = client.
  ENDMETHOD.

  METHOD lif_access~is_request_open.
    r_open = xsdbool( i_request = SWITCH #( i_type
                                            WHEN 'K' THEN open_requests-workbench
                                            WHEN 'W' THEN open_requests-customizing ) ).
  ENDMETHOD.

  METHOD lif_access~get_missing_authority.
    r_missing = missing.
  ENDMETHOD.

  METHOD lif_access~get_state.
    r_state-found = xsdbool( line_exists( rows[ id = i_id ] ) ).
    IF r_state-found = abap_true.
      r_state-values = rows[ id = i_id ]-values.
    ENDIF.
  ENDMETHOD.

  METHOD lif_access~is_in_use.
    r_in_use = xsdbool( i_id = used_by_others
                        OR ( i_ignore_demo = abap_false AND i_id = 8 AND line_exists( rows[ id = 9 ] ) ) ).
  ENDMETHOD.

  METHOD lif_access~create.
    APPEND i_id TO calls.
    IF i_own_session = abap_true.
      own_sessions = own_sessions + 1.
    ENDIF.
    IF i_id <> silent_error.
      APPEND VALUE #( id     = i_id
                      values = SWITCH #( i_id
                                         WHEN 3 THEN `2`
                                         WHEN 4 THEN `0`
                                         WHEN 5 THEN `6`
                                         WHEN 6 THEN `Z_PRC_DEMO_IDOC_INPUT_EQUI / INPUTERROROCCURRED / MASSINPUTFINISHED`
                                                  && ` / IDOCPACKET / IDOCAPPL / INPUTFINISHED`
                                         WHEN 8 THEN `A`
                                         WHEN 9 THEN `ZPRC_DEMO_EQUIPMENT / X / 1` ) ) TO rows.
      IF i_id = 5 AND NOT line_exists( rows[ id = 6 ] ).
        APPEND VALUE #( id     = 6
                        values = `Z_PRC_DEMO_IDOC_INPUT_EQUI / INPUTERROROCCURRED / MASSINPUTFINISHED`
                              && ` / IDOCPACKET / IDOCAPPL / INPUTFINISHED` ) TO rows.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD lif_access~delete.
    APPEND i_id TO calls.
    IF i_own_session = abap_true.
      own_sessions = own_sessions + 1.
    ENDIF.
    IF i_id <> silent_error.
      DELETE rows WHERE id = i_id.
    ENDIF.
  ENDMETHOD.

ENDCLASS.


CLASS ltc_settings DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    TYPES tt_id TYPE STANDARD TABLE OF i WITH EMPTY KEY.

    DATA cut      TYPE REF TO zcl_prc_demo_idoc_settings.
    DATA access   TYPE REF TO ltd_access.
    DATA settings TYPE zcl_prc_demo_idoc_settings=>tt_setting.
    DATA blockers TYPE zcl_prc_demo_idoc_settings=>tt_blocker.

    METHODS setup.
    METHODS test_run_changes_nothing     FOR TESTING.
    METHODS creates_all_in_order         FOR TESTING.
    METHODS missing_module_is_added      FOR TESTING.
    METHODS each_setting_in_own_session  FOR TESTING.
    METHODS single_setting_runs_here     FOR TESTING.
    METHODS second_run_changes_nothing   FOR TESTING.
    METHODS other_values_stop_creation   FOR TESTING.
    METHODS other_events_are_noticed     FOR TESTING.
    METHODS stops_after_silent_error     FOR TESTING.
    METHODS removes_in_reverse_order     FOR TESTING.
    METHODS logical_system_on_request    FOR TESTING.
    METHODS other_values_are_not_removed FOR TESTING.
    METHODS used_setting_is_not_removed  FOR TESTING.
    METHODS partner_stays_with_inbound   FOR TESTING.
    METHODS productive_client_is_refused FOR TESTING.
    METHODS closed_client_is_refused     FOR TESTING.
    METHODS recording_needs_a_request    FOR TESTING.
    METHODS released_request_is_refused  FOR TESTING.
    METHODS authority_is_checked_first   FOR TESTING.

    METHODS create IMPORTING i_go      TYPE abap_bool DEFAULT abap_true
                             i_requests TYPE zcl_prc_demo_idoc_settings=>ty_requests OPTIONAL.
    METHODS remove IMPORTING i_go             TYPE abap_bool DEFAULT abap_true
                             i_logical_system TYPE abap_bool DEFAULT abap_false.
    METHODS status_of IMPORTING i_id            TYPE i
                      RETURNING VALUE(r_status) TYPE zcl_prc_demo_idoc_settings=>ty_status.
    METHODS assert_refused IMPORTING i_code TYPE zcl_prc_demo_idoc_settings=>ty_blocker_code.
ENDCLASS.


CLASS ltc_settings IMPLEMENTATION.

  METHOD setup.
    cut = NEW #( ).
    access = NEW #( ).
    cut->access = access.
  ENDMETHOD.


  METHOD test_run_changes_nothing.
    create( i_go = abap_false ).
    cl_abap_unit_assert=>assert_initial( access->calls ).
    cl_abap_unit_assert=>assert_equals( exp = 9 act = lines( settings ) ).
    LOOP AT settings INTO DATA(setting).
      cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-to_create act = setting-status ).
    ENDLOOP.
  ENDMETHOD.


  METHOD creates_all_in_order.
    " 6 comes with 5
    create( ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE tt_id( ( 1 ) ( 2 ) ( 3 ) ( 4 ) ( 5 ) ( 7 ) ( 8 ) ( 9 ) )
                                        act = access->calls ).
    LOOP AT settings INTO DATA(setting).
      cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-created act = setting-status ).
    ENDLOOP.
  ENDMETHOD.


  METHOD missing_module_is_added.
    access->rows = VALUE #( ( id = 5 values = `6` ) ).
    create( ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-exists act = status_of( 5 ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-created act = status_of( 6 ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( access->calls[ table_line = 6 ] ) ) ).
  ENDMETHOD.


  METHOD each_setting_in_own_session.
    create( ).
    cl_abap_unit_assert=>assert_equals( exp = 8 act = access->own_sessions ).
    CLEAR access->own_sessions.
    remove( ).
    cl_abap_unit_assert=>assert_equals( exp = 8 act = access->own_sessions ).
  ENDMETHOD.


  METHOD single_setting_runs_here.
    " Otherwise the report would start itself again and again
    cut->create( EXPORTING i_go = abap_true i_only = 6
                 IMPORTING e_settings = settings ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( settings ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-created act = status_of( 6 ) ).
    cut->remove( EXPORTING i_go = abap_true i_only = 6
                 IMPORTING e_settings = settings ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-removed act = status_of( 6 ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE tt_id( ( 6 ) ( 6 ) ) act = access->calls ).
    cl_abap_unit_assert=>assert_equals( exp = 0 act = access->own_sessions ).
  ENDMETHOD.


  METHOD second_run_changes_nothing.
    create( ).
    CLEAR access->calls.
    create( ).
    cl_abap_unit_assert=>assert_initial( access->calls ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-exists act = status_of( 9 ) ).
  ENDMETHOD.


  METHOD other_values_stop_creation.
    access->rows = VALUE #( ( id = 5 values = `1` ) ).
    create( ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-differs act = status_of( 5 ) ).
    cl_abap_unit_assert=>assert_initial( access->calls ).
  ENDMETHOD.


  METHOD other_events_are_noticed.
    " The function module is right, but without the events the workflow would not hear of errors
    access->rows = VALUE #( ( id = 6 values = `Z_PRC_DEMO_IDOC_INPUT_EQUI /  /  /  /  / ` ) ).
    create( ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-differs act = status_of( 6 ) ).
  ENDMETHOD.


  METHOD stops_after_silent_error.
    access->silent_error = 5.
    create( ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-created act = status_of( 4 ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-failed act = status_of( 5 ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-not_reached act = status_of( 6 ) ).
    cl_abap_unit_assert=>assert_equals( exp = 5 act = lines( access->calls ) ).
  ENDMETHOD.


  METHOD removes_in_reverse_order.
    create( ).
    CLEAR access->calls.
    remove( ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE tt_id( ( 9 ) ( 8 ) ( 6 ) ( 5 ) ( 4 ) ( 3 ) ( 2 ) ( 1 ) )
                                        act = access->calls ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-kept act = status_of( 7 ) ).
  ENDMETHOD.


  METHOD logical_system_on_request.
    create( ).
    remove( i_logical_system = abap_true ).
    cl_abap_unit_assert=>assert_initial( access->rows ).
  ENDMETHOD.


  METHOD other_values_are_not_removed.
    access->rows = VALUE #( ( id = 4 values = `1` ) ).
    remove( ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-differs act = status_of( 4 ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-missing act = status_of( 3 ) ).
    cl_abap_unit_assert=>assert_initial( access->calls ).
  ENDMETHOD.


  METHOD used_setting_is_not_removed.
    create( ).
    access->used_by_others = 1.
    remove( ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-in_use act = status_of( 1 ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( access->rows[ id = 1 ] ) ) ).
  ENDMETHOD.


  METHOD partner_stays_with_inbound.
    " The inbound parameters have another process code and stay, so their partner stays too
    create( ).
    access->rows[ id = 9 ]-values = `OTHER`.
    remove( ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-differs act = status_of( 9 ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_idoc_settings=>co_status-in_use act = status_of( 8 ) ).
  ENDMETHOD.


  METHOD productive_client_is_refused.
    access->client-cccategory = 'P'.
    create( ).
    assert_refused( zcl_prc_demo_idoc_settings=>co_blocker-productive_client ).
  ENDMETHOD.


  METHOD closed_client_is_refused.
    access->client-cccoractiv = '2'.
    create( ).
    assert_refused( zcl_prc_demo_idoc_settings=>co_blocker-client_closed ).

    access->client = VALUE #( ccnocliind = '3' ).
    create( ).
    assert_refused( zcl_prc_demo_idoc_settings=>co_blocker-all_clients_closed ).
  ENDMETHOD.


  METHOD recording_needs_a_request.
    access->client-cccoractiv = '1'.
    create( ).
    assert_refused( zcl_prc_demo_idoc_settings=>co_blocker-workbench_missing ).
    assert_refused( zcl_prc_demo_idoc_settings=>co_blocker-customizing_missing ).

    access->open_requests = VALUE #( workbench = 'AAAK900001' customizing = 'AAAK900002' ).
    create( i_requests = access->open_requests ).
    cl_abap_unit_assert=>assert_initial( blockers ).
    cl_abap_unit_assert=>assert_equals( exp = 8 act = lines( access->calls ) ).
  ENDMETHOD.


  METHOD released_request_is_refused.
    create( i_requests = VALUE #( workbench = 'AAAK900001' ) ).
    assert_refused( zcl_prc_demo_idoc_settings=>co_blocker-request_not_open ).
  ENDMETHOD.


  METHOD authority_is_checked_first.
    access->missing = `S_TABU_CLI: CLIIDMAINT X`.
    create( ).
    assert_refused( zcl_prc_demo_idoc_settings=>co_blocker-no_authority ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( blockers ) msg = 'Each missing authorization once' ).
  ENDMETHOD.


  METHOD create.
    cut->create( EXPORTING i_go       = i_go
                           i_requests = i_requests
                 IMPORTING e_settings = settings
                           e_blockers = blockers ).
  ENDMETHOD.


  METHOD remove.
    cut->remove( EXPORTING i_go             = i_go
                           i_logical_system = i_logical_system
                 IMPORTING e_settings       = settings
                           e_blockers       = blockers ).
  ENDMETHOD.


  METHOD status_of.
    r_status = settings[ id = i_id ]-status.
  ENDMETHOD.


  METHOD assert_refused.
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( blockers[ code = i_code ] ) ) ).
    cl_abap_unit_assert=>assert_initial( access->calls ).
  ENDMETHOD.

ENDCLASS.
