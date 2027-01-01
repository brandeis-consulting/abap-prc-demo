"! Shared arrangement: two contracts on the test double, billed like one step of
"! the engine. C1 has two items (100.00 and 200.00 less 50 %, total
"! 200.00 EUR); C2 has one item and the error status "Contains Error".
CLASS ltc_billing DEFINITION INHERITING FROM zcl_prc_transition_handlr_test FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS co_msgid         TYPE symsgid     VALUE 'ZPRC_DEMO_BILLING'.
    CONSTANTS co_contract_uuid TYPE sysuuid_x16 VALUE '000000000000000000000000000000C1'.
    CONSTANTS co_with_error    TYPE sysuuid_x16 VALUE '000000000000000000000000000000C2'.
    CONSTANTS co_unknown_uuid  TYPE sysuuid_x16 VALUE '000000000000000000000000000000FF'.

    CLASS-DATA environment TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    METHODS given_limit IMPORTING i_limit         TYPE i
                                  i_contract_uuid TYPE sysuuid_x16 DEFAULT co_contract_uuid.
    "! Bills the contract and expects a failed step with the message as header
    METHODS assert_fails_with IMPORTING i_msgno TYPE symsgno.

    METHODS total_at_limit_is_billed FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS total_above_limit_ends   FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS billed_contract_fails    FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS contract_without_items   FOR TESTING.
    METHODS contract_with_error      FOR TESTING.
    METHODS payload_round_trip       FOR TESTING.
    METHODS prefix_names_contract    FOR TESTING.
ENDCLASS.


CLASS ltc_billing IMPLEMENTATION.

  METHOD class_setup.
    environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZPRC_DEMO_SRVCTR' )
                                                                                 ( 'ZPRC_DEMO_SC_ITM' )
                                                                                 ( 'ZPRC_DEMO_BILLED' ) ) ).
  ENDMETHOD.


  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.


  METHOD setup.
    environment->clear_doubles( ).
    DATA contracts TYPE STANDARD TABLE OF zprc_demo_srvctr WITH EMPTY KEY.
    DATA items     TYPE STANDARD TABLE OF zprc_demo_sc_itm WITH EMPTY KEY.
    contracts = VALUE #( ( uuid = co_contract_uuid error_status = 'N' )
                         ( uuid = co_with_error    error_status = 'E' ) ).
    items = VALUE #( quantity    = 1
                     currency    = 'EUR'
                     parent_uuid = co_contract_uuid
                     ( uuid = '000000000000000000000000000000E1' item_number = '000010' net_price = 100 )
                     ( uuid = '000000000000000000000000000000E2' item_number = '000020' net_price = 200
                       discount_percent = 50 )
                     parent_uuid = co_with_error
                     ( uuid = '000000000000000000000000000000E3' item_number = '000010' net_price = 100
                       discount_percent = 0 ) ).
    environment->insert_test_data( contracts ).
    environment->insert_test_data( items ).
  ENDMETHOD.


  METHOD teardown.
    ROLLBACK ENTITIES.
  ENDMETHOD.


  METHOD given_limit.
    initialize( i_process_class             = zcl_prc_demo_billing_proc=>co_class_name
                i_process_name              = zcl_prc_demo_billing_proc=>co_process_name
                i_processed_object_ext_id   = 'SC-1'
                i_processed_object_ext_uuid = i_contract_uuid
                i_payload_json              = zcl_prc_demo_billing_proc=>to_payload( VALUE #( approval_limit = i_limit ) )
                " No RAP buffer: nothing to simulate
                i_simulate_save             = abap_false ).
  ENDMETHOD.


  METHOD assert_fails_with.
    TRY.
        perform_transition( zif_prc_process=>co_start ).
        cl_abap_unit_assert=>fail( `The step must fail` ).
      CATCH zcx_prc_unit_of_work_failed.
        assert_header( i_msgid = co_msgid i_msgty = 'E' i_msgno = i_msgno ).
    ENDTRY.
  ENDMETHOD.


  METHOD total_at_limit_is_billed.
    given_limit( 200 ).

    DATA(new_state) = perform_transition( zif_prc_process=>co_start ).

    cl_abap_unit_assert=>assert_equals( exp = zif_prc_process=>co_finished act = new_state ).
    assert_header( i_msgid = co_msgid i_msgty = 'S' i_msgno = '005' ).
    SELECT FROM zprc_demo_billed FIELDS SUM( billed_amount ) WHERE contract_uuid = @co_contract_uuid
      INTO @DATA(billed).
    cl_abap_unit_assert=>assert_equals( exp = 200 act = billed ).
  ENDMETHOD.


  METHOD total_above_limit_ends.
    given_limit( 199 ).

    DATA(new_state) = perform_transition( zif_prc_process=>co_start ).

    cl_abap_unit_assert=>assert_equals( act = new_state exp = zif_prc_process=>co_finished msg = 'No retry, no resume' ).
    assert_header( i_msgid = 'ZPRC_DEMO_BILLING' i_msgty = 'E' i_msgno = '004' ).
    " The check is late: both items were calculated before
    assert_message_exists( i_msgid = co_msgid i_msgty = 'I' i_msgno = '003' ).
  ENDMETHOD.


  METHOD billed_contract_fails.
    given_limit( 200 ).
    perform_transition( zif_prc_process=>co_start ).

    given_limit( 200 ).
    assert_fails_with( '002' ).
  ENDMETHOD.


  METHOD contract_without_items.
    given_limit( i_limit         = 200
                 i_contract_uuid = co_unknown_uuid ).
    assert_fails_with( '001' ).
  ENDMETHOD.


  METHOD contract_with_error.
    given_limit( i_limit         = 200
                 i_contract_uuid = co_with_error ).
    assert_fails_with( '007' ).
  ENDMETHOD.


  METHOD payload_round_trip.
    DATA(payload) = VALUE zcl_prc_demo_billing_proc=>ty_payload( approval_limit = 1500 ).
    cl_abap_unit_assert=>assert_equals(
        exp = payload
        act = zcl_prc_demo_billing_proc=>from_payload( zcl_prc_demo_billing_proc=>to_payload( payload ) ) ).
  ENDMETHOD.


  METHOD prefix_names_contract.
    given_limit( 200 ).
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE symsg( msgty = 'I' msgid = co_msgid msgno = '006' msgv1 = 'SC-1' )
        act = get_message_prefix_for_log( zif_prc_process=>co_start ) ).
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
    process = NEW zcl_prc_demo_billing_proc( ).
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
    process = NEW zcl_prc_demo_billing_proc( ).
    cl_abap_unit_assert=>assert_initial(
        process->get_url_for_processed_object( i_processed_object      = '3000000001'
                                               i_processed_object_uuid = VALUE #( ) ) ).
  ENDMETHOD.
ENDCLASS.


"! What the billing run selects: the fixed conditions of the view
"! @testing ZI_PRC_Demo_SrvCtrToBill
CLASS ltc_contracts_to_bill DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PRIVATE SECTION.
    CLASS-DATA environment TYPE REF TO if_cds_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.

    METHODS released_and_not_billed FOR TESTING.
ENDCLASS.


CLASS ltc_contracts_to_bill IMPLEMENTATION.
  METHOD class_setup.
    environment = cl_cds_test_environment=>create( 'ZI_PRC_DEMO_SRVCTRTOBILL' ).
  ENDMETHOD.


  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.


  METHOD released_and_not_billed.
    DATA contracts TYPE STANDARD TABLE OF ZI_PRC_DEMO_ServiceContract WITH EMPTY KEY.
    DATA billed    TYPE STANDARD TABLE OF zprc_demo_billed WITH EMPTY KEY.
    contracts = VALUE #( LifecycleStatus = zcl_prc_demo_cons_checker=>co_released
                         ( UUID = '000000000000000000000000000000C1' ServiceContractID = 'OPEN' )
                         ( UUID = '000000000000000000000000000000C2' ServiceContractID = 'BILLED' )
                         LifecycleStatus = 'A'
                         ( UUID = '000000000000000000000000000000C3' ServiceContractID = 'DRAFT' ) ).
    billed = VALUE #( contract_uuid = '000000000000000000000000000000C2'
                      ( item_number = '000010' )
                      ( item_number = '000020' ) ).
    environment->clear_doubles( ).
    environment->insert_test_data( contracts ).
    environment->insert_test_data( billed ).

    SELECT FROM ZI_PRC_Demo_SrvCtrToBill
      FIELDS ServiceContractID
      WHERE ServiceContractID IN ( 'OPEN', 'BILLED', 'DRAFT' )
      INTO TABLE @DATA(selected).

    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( selected ) ).
    cl_abap_unit_assert=>assert_equals( exp = 'OPEN' act = selected[ 1 ]-ServiceContractID ).
  ENDMETHOD.
ENDCLASS.
