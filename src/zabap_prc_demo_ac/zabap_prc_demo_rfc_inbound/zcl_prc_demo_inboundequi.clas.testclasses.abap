"! STORE keeps what was sent, up to the save; the save would register processed objects
CLASS ltc_store DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    TYPES tt_stored TYPE TABLE FOR READ RESULT zr_prc_demo_inboundequipment\\InboundEquipment.

    CONSTANTS co_sender TYPE zr_prc_demo_inboundequipment-Sender VALUE 'TEST'.
    CONSTANTS co_number TYPE zr_prc_demo_inboundequipment-MessageNumber VALUE '0000000000000042'.
    CONSTANTS co_known  TYPE sysuuid_x16 VALUE '000000000000000000000000000000A1'.

    CLASS-DATA sql_double TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    METHODS wrong_records_are_stored_too   FOR TESTING.
    METHODS message_is_stored_once         FOR TESTING.
    METHODS repeated_message_is_confirmed  FOR TESTING.
    METHODS other_sender_same_number       FOR TESTING.
    METHODS without_number_always_stored   FOR TESTING.

    METHODS store IMPORTING i_sender        TYPE zr_prc_demo_inboundequipment-Sender DEFAULT co_sender
                            i_number        TYPE zr_prc_demo_inboundequipment-MessageNumber DEFAULT co_number
                            i_equipment     TYPE zcl_prc_demo_inboundequi=>tt_equipment OPTIONAL
                  RETURNING VALUE(r_stored) TYPE zcl_prc_demo_inboundequi=>tt_records.
    METHODS read IMPORTING i_records       TYPE zcl_prc_demo_inboundequi=>tt_records
                 RETURNING VALUE(r_stored) TYPE tt_stored.
    METHODS given_message IMPORTING i_number TYPE zr_prc_demo_inboundequipment-MessageNumber.
ENDCLASS.


CLASS ltc_store IMPLEMENTATION.

  METHOD class_setup.
    " STORE reads the view: the double of its table alone would leave it on the real data
    sql_double = cl_osql_test_environment=>create( VALUE #( ( 'ZR_PRC_DEMO_INBOUNDEQUIPMENT' )
                                                            ( 'ZPRC_DEMO_EQIN' )
                                                            ( 'ZPRC_DEMO_EQIN_D' ) ) ).
  ENDMETHOD.


  METHOD class_teardown.
    sql_double->destroy( ).
  ENDMETHOD.


  METHOD setup.
    sql_double->clear_doubles( ).
  ENDMETHOD.


  METHOD teardown.
    ROLLBACK ENTITIES.
  ENDMETHOD.


  METHOD wrong_records_are_stored_too.
    DATA(stored) = read( store( i_equipment = VALUE #( ( equipment_number = 'INB42' serial_number = 'SN-42' )
                                                       ( equipment_number = 'INB43' ) ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = 2 act = lines( stored ) ).
    cl_abap_unit_assert=>assert_equals( exp = 'SN-42'
                                        act = VALUE #( stored[ EquipmentNumber = 'INB42' ]-SerialNumber OPTIONAL ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( stored[ EquipmentNumber = 'INB43' ] ) ) ).
    LOOP AT stored INTO DATA(record).
      cl_abap_unit_assert=>assert_equals( exp = co_sender act = record-Sender ).
      cl_abap_unit_assert=>assert_equals( exp = co_number act = record-MessageNumber ).
    ENDLOOP.
  ENDMETHOD.


  METHOD message_is_stored_once.
    given_message( co_number ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcl_prc_demo_inboundequi=>tt_records( ( co_known ) )
                                        act = store( ) ).
  ENDMETHOD.


  METHOD repeated_message_is_confirmed.
    given_message( co_number ).
    cl_abap_unit_assert=>assert_true(
        zcl_prc_demo_inboundequi=>receive( i_sender         = co_sender
                                           i_message_number = co_number
                                           i_equipment      = VALUE #( ( equipment_number = 'INB42' ) ) ) ).
    SELECT COUNT(*) FROM zprc_demo_eqin INTO @DATA(new_records).
    cl_abap_unit_assert=>assert_equals( exp = 0 act = new_records ).
  ENDMETHOD.


  METHOD other_sender_same_number.
    " Every sender has its own numbers
    given_message( co_number ).
    DATA(records) = store( i_sender = 'OTHER' ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( records ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( records[ table_line = co_known ] ) ) ).
  ENDMETHOD.


  METHOD without_number_always_stored.
    given_message( '' ).
    DATA(records) = store( i_number = '' ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( records ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( records[ table_line = co_known ] ) ) ).
  ENDMETHOD.


  METHOD store.
    DATA(equipment) = i_equipment.
    IF equipment IS INITIAL.
      equipment = VALUE #( ( equipment_number = 'INB42' ) ).
    ENDIF.
    DATA(stored) = zcl_prc_demo_inboundequi=>store( EXPORTING i_sender         = i_sender
                                                              i_message_number = i_number
                                                              i_equipment      = equipment
                                                    IMPORTING e_records        = r_stored ).
    cl_abap_unit_assert=>assert_true( stored ).
  ENDMETHOD.


  METHOD read.
    READ ENTITIES OF zr_prc_demo_inboundequipment
         ENTITY InboundEquipment ALL FIELDS
         WITH VALUE #( FOR uuid IN i_records ( InboundUUID = uuid ) )
         RESULT r_stored.
  ENDMETHOD.


  METHOD given_message.
    DATA records TYPE STANDARD TABLE OF zr_prc_demo_inboundequipment WITH EMPTY KEY.
    records = VALUE #( ( InboundUUID     = co_known
                         EquipmentNumber = 'INB42'
                         Sender          = co_sender
                         MessageNumber   = i_number ) ).
    sql_double->insert_test_data( records ).
  ENDMETHOD.

ENDCLASS.
