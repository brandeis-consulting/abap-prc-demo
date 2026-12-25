"! Shared arrangement of the transition tests: the received record and the
"! data it refers to on test doubles. A test changes the record where it
"! needs another case.
CLASS ltc_transition DEFINITION INHERITING FROM zcl_prc_transition_handlr_test ABSTRACT
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PROTECTED SECTION.
    CONSTANTS co_msgid  TYPE symsgid     VALUE 'ZPRC_DEMO_API_EQUI'.
    CONSTANTS co_record TYPE sysuuid_x16 VALUE '000000000000000000000000000000A1'.
    CONSTANTS co_number TYPE ZR_PRC_DEMO_InboundEquipment-EquipmentNumber VALUE 'INB-TEST'.

    TYPES tt_records TYPE STANDARD TABLE OF ZR_PRC_DEMO_InboundEquipment WITH EMPTY KEY.

    CLASS-DATA sql_double TYPE REF TO if_osql_test_environment.

    CLASS-METHODS create_sql_double.

    "! A correct record without superordinate equipment
    DATA record TYPE ZR_PRC_DEMO_InboundEquipment.

    METHODS arrange.
    "! Replaces the stored records by RECORD and the others
    METHODS given_records IMPORTING i_others TYPE tt_records OPTIONAL.
    METHODS assert_fails IMPORTING i_state  TYPE zif_prc_process=>ty_state
                                   i_header TYPE symsgno
                                   i_cause  TYPE symsgno.
ENDCLASS.


CLASS ltc_transition IMPLEMENTATION.

  METHOD create_sql_double.
    sql_double = cl_osql_test_environment=>create( VALUE #( ( 'ZR_PRC_DEMO_INBOUNDEQUIPMENT' )
                                                            ( 'ZC_PRC_DEMO_EQUIPMENTCATEGORY' )
                                                            ( 'ZI_PRC_DEMO_EQUIPMENTVH' ) ) ).
  ENDMETHOD.

  METHOD arrange.
    record = VALUE #( InboundUUID       = co_record
                      EquipmentNumber   = co_number
                      SerialNumber      = 'SN-1'
                      EquipmentCategory = 'CAT-1' ).
    given_records( ).
    initialize( i_process_class             = zcl_prc_demo_create_equi_proc=>co_class_name
                i_process_name              = zcl_prc_demo_create_equi_proc=>co_process_name
                i_processed_object_ext_id   = CONV #( co_number )
                i_processed_object_ext_uuid = co_record ).
  ENDMETHOD.

  METHOD given_records.
    DATA categories TYPE STANDARD TABLE OF ZC_PRC_DEMO_EquipmentCategory WITH EMPTY KEY.
    DATA equipment  TYPE STANDARD TABLE OF ZI_PRC_DEMO_EquipmentVH WITH EMPTY KEY.

    DATA(records) = VALUE tt_records( BASE i_others ( record ) ).
    categories = VALUE #( ( Identifier = 'CAT-1' ) ).
    equipment  = VALUE #( ( Identifier = 'SUPER-1' ) ( Identifier = '0000000001' ) ).

    sql_double->clear_doubles( ).
    sql_double->insert_test_data( records ).
    sql_double->insert_test_data( categories ).
    sql_double->insert_test_data( equipment ).
  ENDMETHOD.

  METHOD assert_fails.
    TRY.
        perform_transition( i_state ).
        cl_abap_unit_assert=>fail( `The step must fail` ).
      CATCH zcx_prc_unit_of_work_failed.
        assert_header( i_msgid = co_msgid i_msgty = 'E' i_msgno = i_header ).
        assert_message_exists( i_msgid = co_msgid i_msgty = 'E' i_msgno = i_cause ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.


"! The single steps: success, and the error a corrected record heals
CLASS ltc_steps DEFINITION INHERITING FROM ltc_transition FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.

    METHODS validated                      FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS no_serial_number_fails         FOR TESTING.
    METHODS corrected_record_continues     FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS created                        FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS unknown_category_fails         FOR TESTING.
    METHODS serial_number_linked           FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS used_serial_number_fails       FOR TESTING.
    METHODS first_record_keeps_serial_no   FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS installation_required          FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS no_installation_required       FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS installed                      FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS unknown_superordinate_fails    FOR TESTING.
    METHODS deleted_record_fails           FOR TESTING.
    METHODS serial_with_zeros_used_twice   FOR TESTING.
    METHODS superordinate_with_zeros       FOR TESTING RAISING zcx_prc_unit_of_work_failed.
ENDCLASS.


CLASS ltc_steps IMPLEMENTATION.

  METHOD class_setup.
    create_sql_double( ).
  ENDMETHOD.

  METHOD class_teardown.
    sql_double->destroy( ).
  ENDMETHOD.

  METHOD setup.
    arrange( ).
  ENDMETHOD.

  METHOD validated.
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_create_equi_proc=>co_create_equi
                                        act = perform_transition( zif_prc_process=>co_start ) ).
    assert_header( i_msgid = co_msgid i_msgty = 'S' i_msgno = '002' ).
  ENDMETHOD.

  METHOD no_serial_number_fails.
    CLEAR record-SerialNumber.
    given_records( ).
    " Header: the failure message of the transition - the cause stays a detail
    assert_fails( i_state = zif_prc_process=>co_start i_header = '010' i_cause = '001' ).
  ENDMETHOD.

  METHOD corrected_record_continues.
    CLEAR record-SerialNumber.
    given_records( ).
    assert_fails( i_state = zif_prc_process=>co_start i_header = '010' i_cause = '001' ).

    record-SerialNumber = 'SN-2'.
    given_records( ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_create_equi_proc=>co_create_equi
                                        act = perform_transition( zif_prc_process=>co_start ) ).
  ENDMETHOD.

  METHOD created.
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_create_equi_proc=>co_link_serial
                                        act = perform_transition( zcl_prc_demo_create_equi_proc=>co_create_equi ) ).
    assert_header( i_msgid = co_msgid i_msgty = 'S' i_msgno = '004' ).
  ENDMETHOD.

  METHOD unknown_category_fails.
    record-EquipmentCategory = 'CAT-9'.
    given_records( ).
    assert_fails( i_state = zcl_prc_demo_create_equi_proc=>co_create_equi i_header = '011' i_cause = '014' ).
  ENDMETHOD.

  METHOD serial_number_linked.
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_create_equi_proc=>co_check_install
                                        act = perform_transition( zcl_prc_demo_create_equi_proc=>co_link_serial ) ).
    assert_header( i_msgid = co_msgid i_msgty = 'S' i_msgno = '006' ).
  ENDMETHOD.

  METHOD used_serial_number_fails.
    given_records( VALUE #( ( InboundUUID     = '000000000000000000000000000000A2'
                        EquipmentNumber = 'INB-A' SerialNumber = record-SerialNumber ) ) ).
    " Without a failure message the last error of the step is the header
    assert_fails( i_state = zcl_prc_demo_create_equi_proc=>co_link_serial i_header = '005' i_cause = '005' ).
  ENDMETHOD.

  METHOD first_record_keeps_serial_no.
    given_records( VALUE #( ( InboundUUID     = '000000000000000000000000000000A2'
                        EquipmentNumber = 'INB-Z' SerialNumber = record-SerialNumber ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_create_equi_proc=>co_check_install
                                        act = perform_transition( zcl_prc_demo_create_equi_proc=>co_link_serial ) ).
  ENDMETHOD.

  METHOD installation_required.
    record-SuperordinateEquipment = 'SUPER-1'.
    given_records( ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_prc_demo_create_equi_proc=>co_install_equi
                                        act = perform_transition( zcl_prc_demo_create_equi_proc=>co_check_install ) ).
    assert_header( i_msgid = co_msgid i_msgty = 'S' i_msgno = '013' ).
  ENDMETHOD.

  METHOD no_installation_required.
    cl_abap_unit_assert=>assert_equals( exp = zif_prc_process=>co_finished
                                        act = perform_transition( zcl_prc_demo_create_equi_proc=>co_check_install ) ).
    assert_header( i_msgid = co_msgid i_msgty = 'S' i_msgno = '012' ).
  ENDMETHOD.

  METHOD installed.
    record-SuperordinateEquipment = 'SUPER-1'.
    given_records( ).
    cl_abap_unit_assert=>assert_equals( exp = zif_prc_process=>co_finished
                                        act = perform_transition( zcl_prc_demo_create_equi_proc=>co_install_equi ) ).
    assert_header( i_msgid = co_msgid i_msgty = 'S' i_msgno = '008' ).
  ENDMETHOD.

  METHOD unknown_superordinate_fails.
    record-SuperordinateEquipment = 'SUPER-9'.
    given_records( ).
    assert_fails( i_state = zcl_prc_demo_create_equi_proc=>co_install_equi i_header = '007' i_cause = '007' ).
  ENDMETHOD.

  METHOD deleted_record_fails.
    record-InboundUUID = '000000000000000000000000000000A3'.
    given_records( ).
    assert_fails( i_state = zif_prc_process=>co_start i_header = '010' i_cause = '015' ).
  ENDMETHOD.

  METHOD serial_with_zeros_used_twice.
    " Stored with leading zeros by the business object, readable in the message
    record-EquipmentNumber = '0000000043'.
    record-SerialNumber    = '000000000000001001'.
    given_records( VALUE #( ( InboundUUID     = '000000000000000000000000000000A2'
                              EquipmentNumber = '0000000042' SerialNumber = record-SerialNumber ) ) ).
    assert_fails( i_state = zcl_prc_demo_create_equi_proc=>co_link_serial i_header = '005' i_cause = '005' ).
    MESSAGE e005(zprc_demo_api_equi) WITH '1001' '42' INTO DATA(expected).
    cl_abap_unit_assert=>assert_equals( exp = expected act = CONV string( header-message_text ) ).
  ENDMETHOD.

  METHOD superordinate_with_zeros.
    record-SuperordinateEquipment = '0000000001'.
    given_records( ).
    perform_transition( zcl_prc_demo_create_equi_proc=>co_install_equi ).
    MESSAGE s008(zprc_demo_api_equi) WITH '1' INTO DATA(expected).
    cl_abap_unit_assert=>assert_equals( exp = expected act = CONV string( header-message_text ) ).
  ENDMETHOD.

ENDCLASS.


"! The whole path and what surrounds the steps
CLASS ltc_process DEFINITION INHERITING FROM ltc_transition FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PRIVATE SECTION.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.

    METHODS path_with_installation FOR TESTING RAISING zcx_prc_unit_of_work_failed.
    METHODS prefix_names_equipment FOR TESTING.
    METHODS link_leads_to_record   FOR TESTING.
ENDCLASS.


CLASS ltc_process IMPLEMENTATION.

  METHOD class_setup.
    create_sql_double( ).
  ENDMETHOD.

  METHOD class_teardown.
    sql_double->destroy( ).
  ENDMETHOD.

  METHOD setup.
    arrange( ).
  ENDMETHOD.

  METHOD path_with_installation.
    DATA states TYPE string_table.

    record-SuperordinateEquipment = 'SUPER-1'.
    given_records( ).

    " The end state of a step is the start state of the next one
    DATA(state) = zif_prc_process=>co_start.
    WHILE state <> zif_prc_process=>co_finished AND lines( states ) < 10.
      APPEND CONV #( state ) TO states.
      state = perform_transition( state ).
    ENDWHILE.

    cl_abap_unit_assert=>assert_equals(
        exp = VALUE string_table( ( `START` ) ( `CREATE_EQUI` ) ( `LINK_SERIAL` ) ( `CHECK_INSTALL` ) ( `INSTALL_EQUI` ) )
        act = states ).
  ENDMETHOD.

  METHOD prefix_names_equipment.
    cl_abap_unit_assert=>assert_equals(
        exp = VALUE symsg( msgty = 'I' msgid = co_msgid msgno = '009' msgv1 = co_number )
        act = get_message_prefix_for_log( zcl_prc_demo_create_equi_proc=>co_create_equi ) ).
  ENDMETHOD.

  METHOD link_leads_to_record.
    DATA process TYPE REF TO zif_prc_process.
    process = NEW zcl_prc_demo_create_equi_proc( ).
    cl_abap_unit_assert=>assert_equals(
        exp = |#ABAP_PRC_Demo_InboundEquipment-show?EquipmentNumber={ co_number }| &&
              `&InboundUUID=00000000-0000-0000-0000-0000000000a1&IsActiveEntity=true`
        act = process->get_url_for_processed_object( i_processed_object      = CONV #( co_number )
                                                     i_processed_object_uuid = co_record ) ).
  ENDMETHOD.

ENDCLASS.


"! Link from the Processing Center to the received record: the semantic object
"! and action of the target mapping, and the key of exactly this record.
CLASS ltc_link DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS co_first  TYPE sysuuid_x16 VALUE '0123456789ABCDEF0123456789ABCDEF'.
    CONSTANTS co_second TYPE sysuuid_x16 VALUE '0123456789ABCDEF0123456789ABCDE0'.

    METHODS link_has_the_key_of_the_record FOR TESTING.
    METHODS same_number_different_link     FOR TESTING.
    METHODS no_link_without_a_key          FOR TESTING.
    METHODS special_characters_are_escaped FOR TESTING.

    METHODS get_link IMPORTING i_uuid        TYPE sysuuid_x16
                               i_number      TYPE string DEFAULT `0000000042`
                     RETURNING VALUE(r_link) TYPE string.
ENDCLASS.


CLASS ltc_link IMPLEMENTATION.

  METHOD link_has_the_key_of_the_record.
    cl_abap_unit_assert=>assert_equals(
        exp = `#ABAP_PRC_Demo_InboundEquipment-show?EquipmentNumber=0000000042` &&
              `&InboundUUID=01234567-89ab-cdef-0123-456789abcdef&IsActiveEntity=true`
        act = get_link( co_first ) ).
  ENDMETHOD.

  METHOD same_number_different_link.
    " An equipment number can be received more than once
    cl_abap_unit_assert=>assert_differs( exp = get_link( co_first ) act = get_link( co_second ) ).
  ENDMETHOD.

  METHOD no_link_without_a_key.
    cl_abap_unit_assert=>assert_initial( get_link( VALUE #( ) ) ).
  ENDMETHOD.

  METHOD special_characters_are_escaped.
    " Without the second escape, the launchpad reads A%26B as A and a parameter B
    cl_abap_unit_assert=>assert_equals(
        exp = `#ABAP_PRC_Demo_InboundEquipment-show?EquipmentNumber=A%2526B` &&
              `&InboundUUID=01234567-89ab-cdef-0123-456789abcdef&IsActiveEntity=true`
        act = get_link( i_uuid   = co_first
                        i_number = `A&B` ) ).
  ENDMETHOD.

  METHOD get_link.
    DATA(process) = CAST zif_prc_process( NEW zcl_prc_demo_create_equi_proc( ) ).
    r_link = process->get_url_for_processed_object( i_processed_object      = CONV #( i_number )
                                                    i_processed_object_uuid = i_uuid ).
  ENDMETHOD.

ENDCLASS.
