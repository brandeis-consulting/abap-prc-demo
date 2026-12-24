"! Shared arrangement: free items of an open (SC-A), an in-process (SC-B) and a
"! released contract (SC-0) on the test double, assigned like one step of the
"! engine. The released contract comes first by its ID but must not be used.
CLASS ltc_assign DEFINITION INHERITING FROM zcl_prc_transition_handlr_test ABSTRACT
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PROTECTED SECTION.
    CONSTANTS co_msgid     TYPE symsgid     VALUE 'ZPRC_DEMO_EVENT_EQUI'.
    CONSTANTS co_equipment TYPE zprc_demo_sc_itm-equipment_id VALUE 'EQ-TEST'.
    CONSTANTS co_contract  TYPE sysuuid_x16 VALUE '000000000000000000000000000000A0'.
    CONSTANTS co_free_item TYPE sysuuid_x16 VALUE '000000000000000000000000000000A2'.

    CLASS-DATA sql_double TYPE REF TO if_osql_test_environment.

    CLASS-METHODS create_sql_double.

    METHODS given_contracts.
    METHODS given_assignment IMPORTING i_simulate_save TYPE abap_bool DEFAULT abap_true
                                       i_payload_json  TYPE zprc_payload_json OPTIONAL.
    "! Expects a failed step: the reason as message, "not assigned" as header
    METHODS assert_fails_with IMPORTING i_msgno TYPE symsgno.
ENDCLASS.


CLASS ltc_assign IMPLEMENTATION.

  METHOD create_sql_double.
    sql_double = cl_osql_test_environment=>create( VALUE #( ( 'ZPRC_DEMO_SRVCTR' )
                                                            ( 'ZPRC_DEMO_SC_ITM' )
                                                            ( 'ZR_PRC_DEMO_SERVICECONTRACT' )
                                                            ( 'ZR_PRC_DEMO_SERVICECONTRACTITM' ) ) ).
  ENDMETHOD.


  METHOD given_contracts.
    DATA contracts      TYPE STANDARD TABLE OF zprc_demo_srvctr WITH EMPTY KEY.
    DATA items          TYPE STANDARD TABLE OF zprc_demo_sc_itm WITH EMPTY KEY.
    DATA contract_views TYPE STANDARD TABLE OF ZR_PRC_DEMO_ServiceContract WITH EMPTY KEY.
    DATA item_views     TYPE STANDARD TABLE OF ZR_PRC_DEMO_ServiceContractItm WITH EMPTY KEY.

    contracts = VALUE #( ( uuid = '000000000000000000000000000000C0' service_contract_id = 'SC-0'
                           lifecycle_status = zcl_prc_demo_cons_checker=>co_released )
                         ( uuid = co_contract                        service_contract_id = 'SC-A'
                           lifecycle_status = 'A' )
                         ( uuid = '000000000000000000000000000000B0' service_contract_id = 'SC-B'
                           lifecycle_status = 'B' ) ).
    items = VALUE #( ( uuid        = '000000000000000000000000000000C1' parent_uuid = '000000000000000000000000000000C0'
                       item_number = '000010' )
                     ( uuid        = '000000000000000000000000000000A1' parent_uuid = co_contract
                       item_number = '000010' equipment_id = 'EQ-OTHER' )
                     ( uuid        = co_free_item                       parent_uuid = co_contract
                       item_number = '000020' )
                     ( uuid        = '000000000000000000000000000000B1' parent_uuid = '000000000000000000000000000000B0'
                       item_number = '000010' ) ).

    contract_views = VALUE #( FOR c IN contracts ( UUID              = c-uuid
                                                   ServiceContractID = c-service_contract_id
                                                   LifecycleStatus   = c-lifecycle_status ) ).
    item_views = VALUE #( FOR i IN items ( UUID        = i-uuid
                                           ParentUUID  = i-parent_uuid
                                           ItemNumber  = i-item_number
                                           EquipmentId = i-equipment_id ) ).

    sql_double->insert_test_data( contracts ).
    sql_double->insert_test_data( items ).
    sql_double->insert_test_data( contract_views ).
    sql_double->insert_test_data( item_views ).
  ENDMETHOD.


  METHOD given_assignment.
    initialize( i_process_class           = zcl_prc_demo_equi_assign_proc=>co_class_name
                i_process_name            = zcl_prc_demo_equi_assign_proc=>co_process_name
                i_processed_object_ext_id = CONV #( co_equipment )
                i_payload_json            = i_payload_json
                i_simulate_save           = i_simulate_save ).
  ENDMETHOD.


  METHOD assert_fails_with.
    TRY.
        perform_transition( zif_prc_process=>co_start ).
        cl_abap_unit_assert=>fail( `The step must fail` ).
      CATCH zcx_prc_unit_of_work_failed.
        assert_header( i_msgid = co_msgid i_msgty = 'E' i_msgno = '002' ).
        assert_message_exists( i_msgid = co_msgid i_msgty = 'E' i_msgno = i_msgno ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.


"! The assignment through the service contract BO
CLASS ltc_assign_to_contract DEFINITION INHERITING FROM ltc_assign FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    METHODS first_free_item_is_assigned FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS no_free_item_fails          FOR TESTING.
    METHODS result_is_added_to_payload  FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS statuses_of_payload_decide  FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS resume_uses_kept_criteria   FOR TESTING RAISING zcx_prc_unit_of_work_failed.
ENDCLASS.


CLASS ltc_assign_to_contract IMPLEMENTATION.

  METHOD class_setup.
    create_sql_double( ).
  ENDMETHOD.


  METHOD class_teardown.
    sql_double->destroy( ).
  ENDMETHOD.


  METHOD setup.
    sql_double->clear_doubles( ).
    given_assignment( ).
  ENDMETHOD.


  METHOD teardown.
    ROLLBACK ENTITIES.
  ENDMETHOD.


  METHOD first_free_item_is_assigned.
    given_contracts( ).

    DATA(new_state) = perform_transition( zif_prc_process=>co_start ).

    cl_abap_unit_assert=>assert_equals( exp = zif_prc_process=>co_finished act = new_state ).
    assert_header( i_msgid = co_msgid i_msgty = 'S' i_msgno = '001' ).
    READ ENTITIES OF zr_prc_demo_servicecontract
         ENTITY ServiceContractItem
         FIELDS ( EquipmentId )
         WITH VALUE #( ( UUID = co_free_item ) )
         RESULT DATA(items).
    cl_abap_unit_assert=>assert_equals( exp = co_equipment
                                        act = VALUE #( items[ 1 ]-EquipmentId OPTIONAL ) ).
  ENDMETHOD.


  METHOD no_free_item_fails.
    assert_fails_with( '003' ).
  ENDMETHOD.


  METHOD result_is_added_to_payload.
    given_contracts( ).
    given_assignment( i_payload_json = zcl_prc_demo_equi_assign_proc=>to_payload(
                                           zcl_prc_demo_equi_assign_proc=>get_initial_payload( ) ) ).

    perform_transition( zif_prc_process=>co_start ).

    cl_abap_unit_assert=>assert_equals(
        exp = VALUE zcl_prc_demo_equi_assign_proc=>ty_payload(
                        criteria-contract_statuses = VALUE #( ( `A` ) ( `B` ) )
                        assigned_to                = VALUE #( contract_id = `SC-A` item_number = `20` ) )
        act = zcl_prc_demo_equi_assign_proc=>from_payload( payload_json ) ).
  ENDMETHOD.


  METHOD statuses_of_payload_decide.
    given_contracts( ).
    given_assignment( i_payload_json = zcl_prc_demo_equi_assign_proc=>to_payload(
                                           VALUE #( criteria-contract_statuses = VALUE #( ( `B` ) ) ) ) ).

    perform_transition( zif_prc_process=>co_start ).

    cl_abap_unit_assert=>assert_equals(
        exp = `SC-B`
        act = zcl_prc_demo_equi_assign_proc=>from_payload( payload_json )-assigned_to-contract_id ).
  ENDMETHOD.


  METHOD resume_uses_kept_criteria.
    DATA(created_with) = zcl_prc_demo_equi_assign_proc=>to_payload(
                             VALUE #( criteria-contract_statuses = VALUE #( ( `B` ) ) ) ).
    given_assignment( i_payload_json = created_with ).
    assert_fails_with( '003' ).
    cl_abap_unit_assert=>assert_equals( exp = created_with act = payload_json ).

    given_contracts( ).
    perform_transition( zif_prc_process=>co_start ).

    cl_abap_unit_assert=>assert_equals(
        exp = `SC-B`
        act = zcl_prc_demo_equi_assign_proc=>from_payload( payload_json )-assigned_to-contract_id ).
  ENDMETHOD.

ENDCLASS.


"! The contract is locked by another user: the service contract BO is a test double
"! that rejects the update like the lock does
CLASS ltc_locked_contract DEFINITION INHERITING FROM ltc_assign FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CLASS-DATA bo_double TYPE REF TO if_botd_mockemlapi_bo_test_env.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.

    METHODS locked_contract_fails FOR TESTING.
ENDCLASS.


CLASS ltc_locked_contract IMPLEMENTATION.

  METHOD class_setup.
    create_sql_double( ).
    DATA(configuration) = cl_botd_mockemlapi_bo_test_env=>prepare_environment_config( ).
    configuration->set_bdef_dependencies( VALUE #( ( 'ZR_PRC_DEMO_SERVICECONTRACT' ) ) ).
    bo_double = cl_botd_mockemlapi_bo_test_env=>create( configuration ).
  ENDMETHOD.


  METHOD class_teardown.
    bo_double->destroy( ).
    sql_double->destroy( ).
  ENDMETHOD.


  METHOD setup.
    sql_double->clear_doubles( ).
    bo_double->clear_doubles( ).
    " The BO double has no save to simulate
    given_assignment( i_payload_json  = zcl_prc_demo_equi_assign_proc=>to_payload(
                                            zcl_prc_demo_equi_assign_proc=>get_initial_payload( ) )
                      i_simulate_save = abap_false ).
  ENDMETHOD.


  METHOD locked_contract_fails.
    given_contracts( ).
    DATA failed TYPE RESPONSE FOR FAILED EARLY zr_prc_demo_servicecontract.
    failed-servicecontractitem = VALUE #( ( UUID        = co_free_item
                                            %fail-cause = if_abap_behv=>cause-locked ) ).
    DATA(output) = cl_botd_mockemlapi_bldrfactory=>get_output_config_builder(
                       )->for_modify(
                       )->build_output_for_eml(
                       )->set_failed( failed ).
    bo_double->get_test_double( 'ZR_PRC_DEMO_SERVICECONTRACT'
        )->configure_call(
        )->for_modify(
        )->ignore_input(
        )->then_set_output( output ).

    DATA(payload_before) = payload_json.
    assert_fails_with( '004' ).
    " No contract in the payload that the equipment was not assigned to
    cl_abap_unit_assert=>assert_equals( exp = payload_before act = payload_json ).
  ENDMETHOD.

ENDCLASS.
