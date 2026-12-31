"! <p class="shorttext synchronized">ABAP-PRC Demo: Process to create an equipment</p>
"!
"! Processes a record that another system sent (ZCL_PRC_DEMO_INBOUNDEQUI). The steps read the
"! record, there is no payload: who corrects the record in the app and resumes the object
"! continues at the failed step with the corrected data.
"!
"! The checks are real, the creation of the equipment is only simulated.
CLASS zcl_prc_demo_create_equi_proc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_prc_process.

    ALIASES tt_transition FOR zif_prc_process~tt_transition.
    ALIASES ty_state      FOR zif_prc_process~ty_state.

    CONSTANTS co_create_equi   TYPE ty_state VALUE 'CREATE_EQUI'.
    CONSTANTS co_link_serial   TYPE ty_state VALUE 'LINK_SERIAL'.
    CONSTANTS co_check_install TYPE ty_state VALUE 'CHECK_INSTALL'.
    CONSTANTS co_install_equi  TYPE ty_state VALUE 'INSTALL_EQUI'.

    CONSTANTS co_class_name   TYPE zprc_process_impl_class VALUE 'ZCL_PRC_DEMO_CREATE_EQUI_PROC'.
    " Demo processes start with DEMO_, test processes with TEST_ (not productive)
    CONSTANTS co_process_name TYPE zprc_process_name       VALUE 'DEMO_EQUI_TRANSITION'.
ENDCLASS.


CLASS zcl_prc_demo_create_equi_proc IMPLEMENTATION.
  METHOD zif_prc_process~get_process_name.
    r_process_name = co_process_name.
  ENDMETHOD.


  METHOD zif_prc_process~get_process_name_text.
    " Create Equipment from Inbound Data
    MESSAGE s018(zprc_demo_api_equi) INTO r_text.
  ENDMETHOD.


  METHOD zif_prc_process~get_state_text.
    CASE i_state.
      WHEN co_create_equi.
        " Create Equipment
        MESSAGE s019(zprc_demo_api_equi) INTO r_text.
      WHEN co_link_serial.
        " Link Serial Number
        MESSAGE s020(zprc_demo_api_equi) INTO r_text.
      WHEN co_check_install.
        " Check Installation
        MESSAGE s021(zprc_demo_api_equi) INTO r_text.
      WHEN co_install_equi.
        " Install Equipment
        MESSAGE s022(zprc_demo_api_equi) INTO r_text.
    ENDCASE.
  ENDMETHOD.


  METHOD zif_prc_process~get_transitions.
    r_transitions = VALUE tt_transition(
        ( start_state = zif_prc_process~co_start end_state = co_create_equi )
        ( start_state = co_create_equi           end_state = co_link_serial )
        ( start_state = co_link_serial           end_state = co_check_install )
        ( start_state = co_check_install         end_state = co_install_equi )
        ( start_state = co_check_install         end_state = zif_prc_process~co_finished )
        ( start_state = co_install_equi          end_state = zif_prc_process~co_finished )
    ).
  ENDMETHOD.


  METHOD zif_prc_process~get_transition_handler.
    CASE i_start_state.
      WHEN zif_prc_process~co_start.
        r_transition_handler = NEW lcl_validate( ).
      WHEN co_create_equi.
        r_transition_handler = NEW lcl_create_equi( ).
      WHEN co_link_serial.
        r_transition_handler = NEW lcl_link_serial( ).
      WHEN co_check_install.
        r_transition_handler = NEW lcl_check_install( ).
      WHEN co_install_equi.
        r_transition_handler = NEW lcl_install_equi( ).
      WHEN OTHERS.
        " No handler: the engine reports ZPRC_PROCESS_MESSAGE/007
    ENDCASE.
  ENDMETHOD.


  METHOD zif_prc_process~get_url_for_processed_object.
    " Back to the received record, to correct it there. The processed object carries its UUID.
    IF i_processed_object_uuid IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        cl_system_uuid=>convert_uuid_x16_static( EXPORTING uuid     = i_processed_object_uuid
                                                 IMPORTING uuid_c36 = DATA(record_uuid) ).
      CATCH cx_uuid_error.
        " No link rather than a runtime error in the app
        RETURN.
    ENDTRY.
    " EquipmentNumber filters the list by the ID of the received record, InboundUUID opens its page.
    " Escaped twice: as a parameter of the intent, and the intent as a part of the URL.
    DATA(record_id) = escape( val    = escape( val    = |{ i_processed_object }|
                                               format = cl_abap_format=>e_url_full )
                              format = cl_abap_format=>e_url_full ).
    r_relative_url = |#ABAP_PRC_Demo_InboundEquipment-show?EquipmentNumber={ record_id }| &&
                     |&InboundUUID={ to_lower( record_uuid ) }&IsActiveEntity=true|.
  ENDMETHOD.
ENDCLASS.
