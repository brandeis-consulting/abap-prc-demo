CLASS ltc_first_process DEFINITION INHERITING FROM zcl_prc_transition_handlr_test FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    METHODS start_to_finished FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS has_text          FOR TESTING.
ENDCLASS.


CLASS ltc_first_process IMPLEMENTATION.

  METHOD start_to_finished.
    initialize( i_process_class           = zcl_prc_demo_first_process=>co_class_name
                i_process_name            = zcl_prc_demo_first_process=>co_process_name
                i_processed_object_ext_id = '4711'
                " No RAP buffer: nothing to simulate
                i_simulate_save           = abap_false ).
    cl_abap_unit_assert=>assert_equals( act = perform_transition( zif_prc_process=>co_start )
                                        exp = zif_prc_process=>co_finished ).
  ENDMETHOD.


  METHOD has_text.
    DATA(process) = CAST zif_prc_process( NEW zcl_prc_demo_first_process( ) ).
    cl_abap_unit_assert=>assert_not_initial( process->get_process_name_text( ) ).
  ENDMETHOD.

ENDCLASS.
