"! Handler of each state: an unknown state has none, the engine reports it
CLASS ltc_handler DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PRIVATE SECTION.
    METHODS start_has_a_handler    FOR TESTING.
    METHODS unknown_state_has_none FOR TESTING.
ENDCLASS.


CLASS ltc_handler IMPLEMENTATION.
  METHOD start_has_a_handler.
    DATA process TYPE REF TO zif_prc_process.
    process = NEW zcl_prc_demo_adj_run_proc( ).
    cl_abap_unit_assert=>assert_bound(
        process->get_transition_handler( i_start_state      = zif_prc_process=>co_start
                                         i_processed_object = '1' ) ).
  ENDMETHOD.


  METHOD unknown_state_has_none.
    DATA process TYPE REF TO zif_prc_process.
    process = NEW zcl_prc_demo_adj_run_proc( ).
    cl_abap_unit_assert=>assert_not_bound(
        process->get_transition_handler( i_start_state      = 'UNKNOWN'
                                         i_processed_object = '1' ) ).
  ENDMETHOD.
ENDCLASS.


"! Link to the service contract app
CLASS ltc_link DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PRIVATE SECTION.
    METHODS id_is_escaped        FOR TESTING.
    METHODS no_link_without_uuid FOR TESTING.
ENDCLASS.


CLASS ltc_link IMPLEMENTATION.
  METHOD id_is_escaped.
    DATA process TYPE REF TO zif_prc_process.
    process = NEW zcl_prc_demo_adj_run_proc( ).
    " Escaped twice: %20 and %26 of the parameter become %2520 and %2526 in the URL
    cl_abap_unit_assert=>assert_equals(
        exp = `#ABAP_PRC_Demo_ServiceContract-show?S_CTR=1%25202%25263` &&
              `&UUID=00000000-0000-0000-0000-0000000000a1`
        act = process->get_url_for_processed_object(
                  i_processed_object      = '1 2&3'
                  i_processed_object_uuid = '000000000000000000000000000000A1' ) ).
  ENDMETHOD.


  METHOD no_link_without_uuid.
    DATA process TYPE REF TO zif_prc_process.
    process = NEW zcl_prc_demo_adj_run_proc( ).
    cl_abap_unit_assert=>assert_initial(
        process->get_url_for_processed_object( i_processed_object      = '3000000001'
                                               i_processed_object_uuid = VALUE #( ) ) ).
  ENDMETHOD.
ENDCLASS.
