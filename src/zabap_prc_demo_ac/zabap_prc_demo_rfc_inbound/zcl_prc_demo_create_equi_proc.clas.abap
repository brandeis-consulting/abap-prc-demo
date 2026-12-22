CLASS zcl_prc_demo_create_equi_proc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_prc_process.

    ALIASES tt_transition FOR zif_prc_process~tt_transition.
    ALIASES ty_state      FOR zif_prc_process~ty_state.

    CONSTANTS co_create_equi   TYPE ty_state    VALUE 'CREATE_EQUI'.
    CONSTANTS co_link_serial   TYPE ty_state    VALUE 'LINK_SERIAL'.
    CONSTANTS co_check_install TYPE ty_state    VALUE 'CHECK_INSTALL'.
    CONSTANTS co_install_equi  TYPE ty_state    VALUE 'INSTALL_EQUI'.

    CONSTANTS co_class_name    TYPE zprc_process_impl_class VALUE 'ZCL_PRC_DEMO_CREATE_EQUI_PROC'.
    CONSTANTS co_process_name  TYPE zprc_process_name VALUE 'DEMO_EQUI_TRANSITION'.

  PROTECTED SECTION.

  PRIVATE SECTION.

ENDCLASS.



CLASS zcl_prc_demo_create_equi_proc IMPLEMENTATION.


  METHOD zif_prc_process~get_process_name.
    r_process_name = co_process_name.
  ENDMETHOD.

  METHOD zif_prc_process~get_transitions.
    r_transitions = VALUE tt_transition( ( start_state = zif_prc_process~co_start  end_state   = co_create_equi )
                                         ( start_state = co_create_equi            end_state   = co_link_serial )
                                         ( start_state = co_link_serial            end_state   = co_check_install )
                                         ( start_state = co_check_install          end_state   = co_install_equi )
                                         ( start_state = co_install_equi           end_state   = zif_prc_process~co_finished )
                                         ( start_state = co_check_install          end_state   = zif_prc_process~co_finished ) ).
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
    ENDCASE.
  ENDMETHOD.


  METHOD zif_prc_process~get_url_for_processed_object.
    " No link: the scenario only simulates the creation, the equipments EQUI001... do not exist
    CLEAR r_relative_url.
  ENDMETHOD.
ENDCLASS.
