"! <p class="shorttext synchronized">ABAP-PRC Demo: Process for the adjustment run</p>
"!
"! One step START to FINISHED per service contract; errors are simulated by the
"! current second. The process allows simulation: its transition has no effect
"! outside the LUW, so a simulation run of the service contract app processes
"! the contracts and saves only the steps.
CLASS zcl_prc_demo_adj_run_proc DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_prc_process.

    ALIASES tt_transition FOR zif_prc_process~tt_transition.
    ALIASES ty_state      FOR zif_prc_process~ty_state.

    CONSTANTS co_class_name     TYPE zprc_process_impl_class VALUE 'ZCL_PRC_DEMO_ADJ_RUN_PROC'.
    " Demo processes start with DEMO_, test processes with TEST_ (not productive)
    CONSTANTS co_process_name   TYPE zprc_process_name       VALUE 'DEMO_SRV_CTR_ADJ_RUN'.

ENDCLASS.


CLASS zcl_prc_demo_adj_run_proc IMPLEMENTATION.
  METHOD zif_prc_process~get_process_name.
    r_process_name = co_process_name.
  ENDMETHOD.

  METHOD zif_prc_process~get_process_name_text.
    " Rate Adjustment of a Service Contract
    MESSAGE s010(zprc_demo_adjust_run) INTO r_text.
  ENDMETHOD.

  METHOD zif_prc_process~get_transitions.
    r_transitions = VALUE tt_transition( ( start_state = zif_prc_process~co_start  end_state = zif_prc_process~co_finished ) ).
  ENDMETHOD.

  METHOD zif_prc_process~get_transition_handler.
    CASE i_start_state.
      WHEN zif_prc_process~co_start.
        r_transition_handler = NEW lcl_adjust( ).
      WHEN OTHERS.
        " No handler: the engine reports ZPRC_PROCESS_MESSAGE/007
    ENDCASE.
  ENDMETHOD.

  METHOD zif_prc_process~get_url_for_processed_object.
    " The processed object carries the contract UUID (see the run job's select)
    IF i_processed_object_uuid IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        cl_system_uuid=>convert_uuid_x16_static( EXPORTING uuid     = i_processed_object_uuid
                                                 IMPORTING uuid_c36 = DATA(contract_uuid) ).
      CATCH cx_uuid_error.
        " No link rather than a runtime error in the app
        RETURN.
    ENDTRY.
    " Contract app: S_CTR (contract ID) filters the list, the key UUID opens the page. Escaped
    " twice: as a parameter of the intent, and the intent as a part of the URL.
    DATA(contract_id) = escape( val    = escape( val    = |{ i_processed_object }|
                                                 format = cl_abap_format=>e_url_full )
                                format = cl_abap_format=>e_url_full ).
    r_relative_url = |#ABAP_PRC_Demo_ServiceContract-show?S_CTR={ contract_id }| &&
                     |&UUID={ to_lower( contract_uuid ) }|.
  ENDMETHOD.

  METHOD zif_prc_process~supports_simulation.
    " The adjustment changes nothing outside its LUW: the rollback of a simulation undoes it
    r_result = abap_true.
  ENDMETHOD.
ENDCLASS.
