"! The function module, called in the same session. Tested up to the save of new
"! records; the save would register processed objects.
CLASS ltc_receive DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS co_sender TYPE zprc_demo_eqin-sender VALUE 'TEST'.
    CONSTANTS co_number TYPE zprc_demo_eqin-message_number VALUE '42'.

    CLASS-DATA sql_double TYPE REF TO if_osql_test_environment.
    DATA equipment TYPE zprc_demo_t_inboundequi.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    METHODS repeated_message_is_confirmed FOR TESTING.
    METHODS no_equipment_is_an_error      FOR TESTING.
    METHODS authority_is_checked          FOR TESTING RAISING cx_static_check.

    METHODS receive RETURNING VALUE(r_return) TYPE bapiret2.
ENDCLASS.


CLASS ltc_receive IMPLEMENTATION.

  METHOD class_setup.
    " The view too: a message number that is already stored is looked up there
    sql_double = cl_osql_test_environment=>create( VALUE #( ( 'ZR_PRC_DEMO_INBOUNDEQUIPMENT' )
                                                            ( 'ZPRC_DEMO_EQIN' )
                                                            ( 'ZPRC_DEMO_EQIN_D' ) ) ).
  ENDMETHOD.


  METHOD class_teardown.
    sql_double->destroy( ).
  ENDMETHOD.


  METHOD setup.
    sql_double->clear_doubles( ).
    equipment = VALUE #( ( equipment_number = 'RFC42' serial_number = 'SN-42' ) ).
  ENDMETHOD.


  METHOD teardown.
    ROLLBACK ENTITIES.
    cl_aunit_authority_check=>get_controller( )->reset( ).
  ENDMETHOD.


  METHOD repeated_message_is_confirmed.
    DATA records TYPE STANDARD TABLE OF zr_prc_demo_inboundequipment WITH EMPTY KEY.
    records = VALUE #( ( InboundUUID     = '000000000000000000000000000000A1'
                         EquipmentNumber = 'RFC42'
                         Sender          = co_sender
                         MessageNumber   = co_number ) ).
    sql_double->insert_test_data( records ).

    DATA(return) = receive( ).
    cl_abap_unit_assert=>assert_equals( exp = 'S' act = return-type ).
    cl_abap_unit_assert=>assert_equals( exp = '1' act = return-message_v1 msg = 'Number of equipment' ).
    SELECT COUNT(*) FROM zprc_demo_eqin INTO @DATA(new_records).
    cl_abap_unit_assert=>assert_equals( exp = 0 act = new_records ).
  ENDMETHOD.


  METHOD no_equipment_is_an_error.
    CLEAR equipment.
    DATA(return) = receive( ).
    cl_abap_unit_assert=>assert_equals( exp = 'E' act = return-type ).
    cl_abap_unit_assert=>assert_equals( exp = '024' act = return-number ).
  ENDMETHOD.


  METHOD authority_is_checked.
    cl_aunit_authority_check=>get_controller( )->restrict_authorizations_to(
        auth_objset = cl_aunit_authority_check=>create_auth_object_set( ) ).
    DATA(return) = receive( ).
    cl_abap_unit_assert=>assert_equals( exp = 'E' act = return-type ).
    cl_abap_unit_assert=>assert_equals( exp = '026' act = return-number ).
  ENDMETHOD.


  METHOD receive.
    CALL FUNCTION 'Z_PRC_DEMO_RFC_RECEIVE_EQUI'
      EXPORTING
        i_sender         = co_sender
        i_message_number = co_number
        i_equipment      = equipment
      IMPORTING
        e_return         = r_return.
  ENDMETHOD.

ENDCLASS.
