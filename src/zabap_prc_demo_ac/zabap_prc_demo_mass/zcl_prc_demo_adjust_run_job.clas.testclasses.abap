CLASS ltc_job DEFINITION DEFERRED.
CLASS zcl_prc_demo_adjust_run_job DEFINITION LOCAL FRIENDS ltc_job.


"! What the job offers and selects, without a run
CLASS ltc_job DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PRIVATE SECTION.
    CLASS-DATA sql_double TYPE REF TO if_osql_test_environment.
    DATA job TYPE REF TO zcl_prc_demo_adjust_run_job.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.

    METHODS parameters           FOR TESTING.
    METHODS texts                FOR TESTING.
    METHODS process_of_the_job   FOR TESTING.
    METHODS each_object_once     FOR TESTING RAISING cx_apj_rt_content.
    METHODS selection_by_id      FOR TESTING RAISING cx_apj_rt_content.
    METHODS simulation_parameter FOR TESTING.
ENDCLASS.


CLASS ltc_job IMPLEMENTATION.
  METHOD class_setup.
    sql_double = cl_osql_test_environment=>create( VALUE #( ( 'ZI_PRC_DEMO_SRVCTRITEMSEL' ) ) ).
  ENDMETHOD.


  METHOD class_teardown.
    sql_double->destroy( ).
  ENDMETHOD.


  METHOD setup.
    DATA rows TYPE STANDARD TABLE OF ZI_PRC_Demo_SrvCtrItemSel WITH EMPTY KEY.
    " Two rows of the first object, one of the second
    rows = VALUE #(
        ( ItemUUID = '1' ServiceContractID = '1' ContractUUID = '000000000000000000000000000000A1' )
        ( ItemUUID = '2' ServiceContractID = '1' ContractUUID = '000000000000000000000000000000A1' )
        ( ItemUUID = '3' ServiceContractID = '2' ContractUUID = '000000000000000000000000000000A2' ) ).
    sql_double->clear_doubles( ).
    sql_double->insert_test_data( rows ).
    job = NEW #( ).
  ENDMETHOD.


  METHOD parameters.
    job->if_apj_dt_exec_object~get_parameters( IMPORTING et_parameter_def = DATA(definitions) ).
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table(
                  ( `S_CTR` )
                  ( `S_SOLD` )
                  ( `S_SHIP` )
                  ( `S_LIFE` )
                  ( `S_ERR` )
                  ( `P_EQCAT` )
                  ( `P_MAT` )
                  ( `P_DISC` )
                  ( `P_SIM` )
                  ( `P_UUID` ) )
        act = VALUE string_table( FOR d IN definitions ( CONV string( d-selname ) ) ) ).
  ENDMETHOD.


  METHOD texts.
    cl_abap_unit_assert=>assert_not_initial( job->get_application_name_text( ) ).
  ENDMETHOD.


  METHOD process_of_the_job.
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE zcl_prc_run_job=>ty_process( name          = zcl_prc_demo_adj_run_proc=>co_process_name
                                                 factory_class = zcl_prc_demo_adj_run_proc=>co_class_name )
        act = job->get_process( ) ).
  ENDMETHOD.


  METHOD each_object_once.
    DATA(objects) = job->select( i_select_options   = VALUE #( )
                                 i_parameter_values = VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 2 act = lines( objects ) ).
  ENDMETHOD.


  METHOD selection_by_id.
    DATA(objects) = job->select(
        i_select_options   = VALUE #( ( name   = zcl_prc_demo_adjust_run_job=>co_parameter-contract_id
                                        ranges = VALUE #( ( sign = 'I' option = 'EQ' low = '2' ) ) ) )
        i_parameter_values = VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE zcl_prc_run_job=>tt_objects( ( id = '2' uuid = '000000000000000000000000000000A2' ) )
        act = objects ).
  ENDMETHOD.


  METHOD simulation_parameter.
    cl_abap_unit_assert=>assert_equals(
        exp = abap_true
        act = job->is_simulation(
                  i_select_options   = VALUE #( )
                  i_parameter_values = VALUE #( ( name  = zcl_prc_demo_adjust_run_job=>co_parameter-simulation
                                                  value = abap_true ) ) ) ).
    cl_abap_unit_assert=>assert_equals(
        exp = abap_false
        act = job->is_simulation( i_select_options   = VALUE #( )
                                  i_parameter_values = VALUE #( ) ) ).
  ENDMETHOD.
ENDCLASS.
