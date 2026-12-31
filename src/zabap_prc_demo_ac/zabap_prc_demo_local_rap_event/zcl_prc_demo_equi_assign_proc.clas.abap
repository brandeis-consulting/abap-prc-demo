CLASS zcl_prc_demo_equi_assign_proc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_prc_process.

    ALIASES tt_transition FOR zif_prc_process~tt_transition.
    ALIASES ty_state      FOR zif_prc_process~ty_state.

    CONSTANTS co_class_name    TYPE zprc_process_impl_class VALUE 'ZCL_PRC_DEMO_EQUI_ASSIGN_PROC'.
    CONSTANTS co_process_name  TYPE zprc_process_name VALUE 'DEMO_EQUI_ASSIGN_CONTRACT'.

    " Payload: what the assignment needs besides the equipment, and what it found
    TYPES: BEGIN OF ty_payload,
             BEGIN OF criteria,
               "! Lifecycle statuses of the contracts that may get the equipment
               contract_statuses TYPE string_table,
             END OF criteria,
             "! Filled by the step: keys as they are stored, with leading zeros. Whoever
             "! reads the payload finds the contract item with them.
             BEGIN OF assigned_to,
               contract_id TYPE string,
               item_number TYPE string,
             END OF assigned_to,
           END OF ty_payload.

    "! @parameter r_payload | Payload of a new equipment: contracts that are open (A) or in process (B)
    CLASS-METHODS get_initial_payload RETURNING VALUE(r_payload) TYPE ty_payload.

    "! @parameter i_payload | Payload of the object
    "! @parameter r_json    | The payload as JSON
    CLASS-METHODS to_payload IMPORTING i_payload     TYPE ty_payload
                             RETURNING VALUE(r_json) TYPE zprc_payload_json.

    "! @parameter i_json    | The payload as JSON
    "! @parameter r_payload | Payload of the object; the initial payload if the object has none
    CLASS-METHODS from_payload IMPORTING i_json           TYPE zprc_payload_json
                               RETURNING VALUE(r_payload) TYPE ty_payload.

  PROTECTED SECTION.

  PRIVATE SECTION.

ENDCLASS.



CLASS zcl_prc_demo_equi_assign_proc IMPLEMENTATION.


  METHOD get_initial_payload.
    r_payload-criteria-contract_statuses = VALUE #( ( `A` ) ( `B` ) ).
  ENDMETHOD.


  METHOD to_payload.
    r_json = xco_cp_json=>data->from_abap( i_payload )->to_string( ).
  ENDMETHOD.


  METHOD from_payload.
    IF i_json IS INITIAL.
      r_payload = get_initial_payload( ).
      RETURN.
    ENDIF.
    " Not caught: an invalid payload must not assign the equipment to a wrong contract
    xco_cp_json=>data->from_string( i_json )->write_to( REF #( r_payload ) ).
  ENDMETHOD.


  METHOD zif_prc_process~get_process_name.
    r_process_name = co_process_name.
  ENDMETHOD.

  METHOD zif_prc_process~get_process_name_text.
    " Assign Equipment to a Service Contract
    MESSAGE s006(zprc_demo_event_equi) INTO r_text.
  ENDMETHOD.

  METHOD zif_prc_process~get_transitions.
    r_transitions = VALUE tt_transition( ( start_state = zif_prc_process~co_start  end_state   = zif_prc_process~co_finished ) ).
  ENDMETHOD.


  METHOD zif_prc_process~get_transition_handler.
    CASE i_start_state.
      WHEN zif_prc_process~co_start.
        r_transition_handler = NEW lcl_assign_to_srv_ctr( ).
      WHEN OTHERS.
        " No handler: the engine reports ZPRC_PROCESS_MESSAGE/007
    ENDCASE.
  ENDMETHOD.


  METHOD zif_prc_process~get_url_for_processed_object.
    " The identifier filters the list, the complete key opens the page. Escaped twice: as
    " a parameter of the intent, and the intent as a part of the URL.
    DATA(identifier) = escape( val    = escape( val    = |{ i_processed_object }|
                                                format = cl_abap_format=>e_url_full )
                               format = cl_abap_format=>e_url_full ).
    r_relative_url = |#ABAP_PRC_Demo_Equipment-show?Identifier={ identifier }&IsActiveEntity=true|.
  ENDMETHOD.
ENDCLASS.
