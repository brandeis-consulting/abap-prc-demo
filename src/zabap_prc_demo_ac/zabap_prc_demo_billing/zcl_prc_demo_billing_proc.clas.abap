"! <p class="shorttext synchronized">ABAP-PRC Demo: Process for the billing run</p>
"!
"! One step START to FINISHED per service contract: bills every item and then checks the total
"! against the approval limit of the run. The total is known only after all items are priced, so
"! the check cannot run before the billing. Above the limit the object ends with an error
"! (ERRORS_ALLOWED): FINISHED, no retry, no resume, since the same limit would apply again. The
"! engine rolls back the billed items.
"!
"! A contract with the error status "Contains Error" fails the step instead. This error can be
"! corrected: check the contract in the service contract app and resume the object.
"!
"! The approval limit is a parameter of the run in the currency of the contract. It is not
"! contract data, so it travels in the payload.
CLASS zcl_prc_demo_billing_proc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_prc_process.

    ALIASES tt_transition FOR zif_prc_process~tt_transition.
    ALIASES ty_state      FOR zif_prc_process~ty_state.

    CONSTANTS co_class_name   TYPE zprc_process_impl_class VALUE 'ZCL_PRC_DEMO_BILLING_PROC'.
    " Demo processes start with DEMO_, test processes with TEST_ (not productive)
    CONSTANTS co_process_name TYPE zprc_process_name       VALUE 'DEMO_BILLING'.

    " Values of the run that every object needs besides its ID
    TYPES: BEGIN OF ty_payload,
             approval_limit TYPE i,
           END OF ty_payload.

    "! @parameter i_payload | Values of the run for one object
    "! @parameter r_json    | The payload as JSON
    CLASS-METHODS to_payload IMPORTING i_payload     TYPE ty_payload
                             RETURNING VALUE(r_json) TYPE zprc_payload_json.

    "! @parameter i_json    | The payload as JSON
    "! @parameter r_payload | Values of the run for one object
    CLASS-METHODS from_payload IMPORTING i_json           TYPE zprc_payload_json
                               RETURNING VALUE(r_payload) TYPE ty_payload.
ENDCLASS.


CLASS zcl_prc_demo_billing_proc IMPLEMENTATION.
  METHOD zif_prc_process~get_process_name.
    r_process_name = co_process_name.
  ENDMETHOD.


  METHOD zif_prc_process~get_process_name_text.
    " Billing of a Service Contract
    MESSAGE s008(zprc_demo_billing) INTO r_text.
  ENDMETHOD.


  METHOD zif_prc_process~get_transitions.
    r_transitions = VALUE tt_transition(
        ( start_state = zif_prc_process~co_start end_state = zif_prc_process~co_finished errors_allowed = abap_true )
    ).
  ENDMETHOD.


  METHOD zif_prc_process~get_transition_handler.
    CASE i_start_state.
      WHEN zif_prc_process~co_start.
        r_transition_handler = NEW lcl_bill( ).
      WHEN OTHERS.
        " No handler: the engine reports ZPRC_PROCESS_MESSAGE/007
    ENDCASE.
  ENDMETHOD.


  METHOD zif_prc_process~get_url_for_processed_object.
    " The processed object carries the UUID of the contract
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
    " S_CTR filters the list by the ID of the contract, UUID opens its page.
    " Escaped twice: as a parameter of the intent, and the intent as a part of the URL.
    DATA(contract_id) = escape( val    = escape( val    = |{ i_processed_object }|
                                                 format = cl_abap_format=>e_url_full )
                                format = cl_abap_format=>e_url_full ).
    r_relative_url = |#ABAP_PRC_Demo_ServiceContract-show?S_CTR={ contract_id }| &&
                     |&UUID={ to_lower( contract_uuid ) }|.
  ENDMETHOD.


  METHOD zif_prc_process~supports_simulation.
    r_result = abap_false.
  ENDMETHOD.


  METHOD to_payload.
    r_json = xco_cp_json=>data->from_abap( i_payload )->to_string( ).
  ENDMETHOD.


  METHOD from_payload.
    " Not caught: an invalid payload must not process the object with wrong values
    xco_cp_json=>data->from_string( i_json )->write_to( REF #( r_payload ) ).
  ENDMETHOD.
ENDCLASS.
