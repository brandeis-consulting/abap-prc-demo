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

    "! @parameter i_taken_meanwhile    | The free item of SC-A has got an equipment after the step selected it
    "! @parameter i_released_meanwhile | SC-A was released after the step selected its item
    METHODS given_contracts IMPORTING i_taken_meanwhile    TYPE abap_bool DEFAULT abap_false
                                      i_released_meanwhile TYPE abap_bool DEFAULT abap_false.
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

    " The step selects the item through the views and reads it again from the tables:
    " what differs only in the tables has changed in between
    IF i_taken_meanwhile = abap_true.
      items[ uuid = co_free_item ]-equipment_id = 'EQ-OTHER'.
    ENDIF.
    IF i_released_meanwhile = abap_true.
      contracts[ uuid = co_contract ]-lifecycle_status = zcl_prc_demo_cons_checker=>co_released.
    ENDIF.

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
    METHODS item_taken_meanwhile_fails  FOR TESTING.
    METHODS released_meanwhile_fails    FOR TESTING.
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


  METHOD item_taken_meanwhile_fails.
    given_contracts( i_taken_meanwhile = abap_true ).
    assert_fails_with( '007' ).
  ENDMETHOD.


  METHOD released_meanwhile_fails.
    given_contracts( i_released_meanwhile = abap_true ).
    assert_fails_with( '007' ).
  ENDMETHOD.


  METHOD result_is_added_to_payload.
    given_contracts( ).
    given_assignment( i_payload_json = zcl_prc_demo_equi_assign_proc=>to_payload(
                                           zcl_prc_demo_equi_assign_proc=>get_initial_payload( ) ) ).

    perform_transition( zif_prc_process=>co_start ).

    cl_abap_unit_assert=>assert_equals(
        exp = VALUE zcl_prc_demo_equi_assign_proc=>ty_payload(
                        criteria-contract_statuses = VALUE #( ( `A` ) ( `B` ) )
                        assigned_to                = VALUE #( contract_id = `SC-A` item_number = `000020` ) )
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


"! Contract and item number in the payload and in the message: the payload holds
"! the stored key and leads back to exactly this contract, the message the
"! readable number. No blanks are added and no characters are lost.
CLASS ltc_number_formats DEFINITION INHERITING FROM ltc_assign FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS co_released_neighbour TYPE sysuuid_x16 VALUE '000000000000000000000000000000B0'.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    METHODS leading_zeros            FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS shorter_than_the_field   FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS full_length              FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS alphanumeric             FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS alphanumeric_with_zeros  FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS alphanumeric_with_blanks FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS zeros_at_the_end         FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS initial_contract_number  FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS item_with_full_length    FOR TESTING RAISING zcx_prc_unit_of_work_failed.

    "! @parameter i_neighbour | A released contract whose number looks almost the same
    METHODS assert_formats IMPORTING i_contract          TYPE zprc_demo_srvctr-service_contract_id
                                     i_item              TYPE zprc_demo_sc_itm-item_number DEFAULT '000900'
                                     i_neighbour         TYPE zprc_demo_srvctr-service_contract_id OPTIONAL
                                     i_readable_contract TYPE string
                                     i_readable_item     TYPE string DEFAULT `900`
                           RAISING   zcx_prc_unit_of_work_failed.
ENDCLASS.


CLASS ltc_number_formats IMPLEMENTATION.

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


  METHOD leading_zeros.
    assert_formats( i_contract = '0000000042' i_neighbour = '42' i_readable_contract = `42` ).
  ENDMETHOD.


  METHOD shorter_than_the_field.
    " Stored without leading zeros: not the same contract as 0000000042
    assert_formats( i_contract = '42' i_neighbour = '0000000042' i_readable_contract = `42` ).
  ENDMETHOD.


  METHOD full_length.
    assert_formats( i_contract = '3000000001' i_readable_contract = `3000000001` ).
  ENDMETHOD.


  METHOD alphanumeric.
    assert_formats( i_contract = 'SC-0000042' i_readable_contract = `SC-0000042` ).
  ENDMETHOD.


  METHOD alphanumeric_with_zeros.
    " Leading zeros of an alphanumeric number are part of the number
    assert_formats( i_contract = '00SC42' i_neighbour = 'SC42' i_readable_contract = `00SC42` ).
  ENDMETHOD.


  METHOD alphanumeric_with_blanks.
    assert_formats( i_contract = 'SC  42' i_neighbour = 'SC 42' i_readable_contract = `SC  42` ).
  ENDMETHOD.


  METHOD zeros_at_the_end.
    assert_formats( i_contract = '0000004200' i_neighbour = '0000000042' i_readable_contract = `4200` ).
  ENDMETHOD.


  METHOD initial_contract_number.
    assert_formats( i_contract = '' i_readable_contract = `` ).
  ENDMETHOD.


  METHOD item_with_full_length.
    assert_formats( i_contract          = '3000000001'
                    i_item              = '123456'
                    i_readable_contract = `3000000001`
                    i_readable_item     = `123456` ).
  ENDMETHOD.


  METHOD assert_formats.
    DATA contracts      TYPE STANDARD TABLE OF zprc_demo_srvctr WITH EMPTY KEY.
    DATA items          TYPE STANDARD TABLE OF zprc_demo_sc_itm WITH EMPTY KEY.
    DATA contract_views TYPE STANDARD TABLE OF ZR_PRC_DEMO_ServiceContract WITH EMPTY KEY.
    DATA item_views     TYPE STANDARD TABLE OF ZR_PRC_DEMO_ServiceContractItm WITH EMPTY KEY.

    contracts = VALUE #( ( uuid = co_contract service_contract_id = i_contract lifecycle_status = 'A' ) ).
    IF i_neighbour IS NOT INITIAL.
      INSERT VALUE #( uuid                = co_released_neighbour
                      service_contract_id = i_neighbour
                      lifecycle_status    = zcl_prc_demo_cons_checker=>co_released ) INTO TABLE contracts.
    ENDIF.
    items = VALUE #( ( uuid = co_free_item parent_uuid = co_contract item_number = i_item ) ).
    contract_views = VALUE #( FOR c IN contracts ( UUID              = c-uuid
                                                   ServiceContractID = c-service_contract_id
                                                   LifecycleStatus   = c-lifecycle_status ) ).
    item_views = VALUE #( FOR i IN items ( UUID       = i-uuid
                                           ParentUUID = i-parent_uuid
                                           ItemNumber = i-item_number ) ).
    sql_double->insert_test_data( contracts ).
    sql_double->insert_test_data( items ).
    sql_double->insert_test_data( contract_views ).
    sql_double->insert_test_data( item_views ).

    perform_transition( zif_prc_process=>co_start ).

    " Payload: the stored keys, nothing added and nothing lost
    DATA(assigned_to) = zcl_prc_demo_equi_assign_proc=>from_payload( payload_json )-assigned_to.
    cl_abap_unit_assert=>assert_equals( exp = CONV string( i_contract ) act = assigned_to-contract_id ).
    cl_abap_unit_assert=>assert_equals( exp = CONV string( i_item ) act = assigned_to-item_number ).

    " The way back: exactly this contract, not its neighbour
    DATA(contract_key) = CONV zprc_demo_srvctr-service_contract_id( assigned_to-contract_id ).
    DATA(item_key)     = CONV zprc_demo_sc_itm-item_number( assigned_to-item_number ).
    SELECT FROM zr_prc_demo_servicecontractitm AS item
             INNER JOIN zr_prc_demo_servicecontract AS contract ON contract~UUID = item~ParentUUID
           FIELDS item~UUID
           WHERE contract~ServiceContractID = @contract_key
             AND item~ItemNumber            = @item_key
           INTO TABLE @DATA(found).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( found ) ).
    cl_abap_unit_assert=>assert_equals( exp = co_free_item act = found[ 1 ]-UUID ).

    " Message: readable
    MESSAGE s001(zprc_demo_event_equi) WITH co_equipment i_readable_contract i_readable_item INTO DATA(expected).
    cl_abap_unit_assert=>assert_equals( exp = expected act = CONV string( header-message_text ) ).
  ENDMETHOD.

ENDCLASS.


"! Handler of each state: an unknown state has none, the engine reports it
CLASS ltc_handler DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PRIVATE SECTION.
    METHODS start_has_a_handler    FOR TESTING.
    METHODS unknown_state_has_none FOR TESTING.
ENDCLASS.


CLASS ltc_handler IMPLEMENTATION.
  METHOD start_has_a_handler.
    DATA process TYPE REF TO zif_prc_process.
    process = NEW zcl_prc_demo_equi_assign_proc( ).
    cl_abap_unit_assert=>assert_bound(
        process->get_transition_handler( i_start_state      = zif_prc_process=>co_start
                                         i_processed_object = '1' ) ).
  ENDMETHOD.


  METHOD unknown_state_has_none.
    DATA process TYPE REF TO zif_prc_process.
    process = NEW zcl_prc_demo_equi_assign_proc( ).
    cl_abap_unit_assert=>assert_not_bound(
        process->get_transition_handler( i_start_state      = 'UNKNOWN'
                                         i_processed_object = '1' ) ).
  ENDMETHOD.
ENDCLASS.
