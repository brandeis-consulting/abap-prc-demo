"! Numbers are stored in one format, whoever writes them: with and without
"! leading zeros is the same number. Tested on the business object itself, up to
"! the save; the save would register processed objects.
CLASS ltc_number_formats DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    TYPES ty_record TYPE STRUCTURE FOR READ RESULT zr_prc_demo_inboundequipment\\InboundEquipment.

    CLASS-DATA sql_double TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    METHODS leading_zeros_are_added    FOR TESTING.
    METHODS stored_format_is_kept      FOR TESTING.
    METHODS alphanumeric_is_kept       FOR TESTING.
    METHODS full_length_is_kept        FOR TESTING.
    METHODS initial_stays_initial      FOR TESTING.
    METHODS both_inputs_are_the_same   FOR TESTING.
    METHODS correction_gets_the_format FOR TESTING.

    METHODS create IMPORTING i_equipment     TYPE ty_record-EquipmentNumber OPTIONAL
                             i_serial        TYPE ty_record-SerialNumber OPTIONAL
                             i_category      TYPE ty_record-EquipmentCategory OPTIONAL
                             i_superordinate TYPE ty_record-SuperordinateEquipment OPTIONAL
                   RETURNING VALUE(r_record) TYPE ty_record.
    METHODS read IMPORTING i_uuid          TYPE ty_record-InboundUUID
                 RETURNING VALUE(r_record) TYPE ty_record.
ENDCLASS.


CLASS ltc_number_formats IMPLEMENTATION.

  METHOD class_setup.
    sql_double = cl_osql_test_environment=>create( VALUE #( ( 'ZPRC_DEMO_EQIN' )
                                                            ( 'ZPRC_DEMO_EQIN_D' )
                                                            ( 'ZR_PRC_PROCESSEDOBJECTTP' ) ) ).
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


  METHOD leading_zeros_are_added.
    DATA(record) = create( i_equipment     = '42'
                           i_serial        = '1001'
                           i_category      = '7'
                           i_superordinate = '1' ).

    cl_abap_unit_assert=>assert_equals( exp = '0000000042'         act = record-EquipmentNumber ).
    cl_abap_unit_assert=>assert_equals( exp = '000000000000001001' act = record-SerialNumber ).
    cl_abap_unit_assert=>assert_equals( exp = '0000000007'         act = record-EquipmentCategory ).
    cl_abap_unit_assert=>assert_equals( exp = '0000000001'         act = record-SuperordinateEquipment ).
  ENDMETHOD.


  METHOD stored_format_is_kept.
    DATA(record) = create( i_equipment     = '0000000042'
                           i_serial        = '000000000000001001'
                           i_superordinate = '0000000001' ).

    cl_abap_unit_assert=>assert_equals( exp = '0000000042'         act = record-EquipmentNumber ).
    cl_abap_unit_assert=>assert_equals( exp = '000000000000001001' act = record-SerialNumber ).
    cl_abap_unit_assert=>assert_equals( exp = '0000000001'         act = record-SuperordinateEquipment ).
  ENDMETHOD.


  METHOD alphanumeric_is_kept.
    " Leading zeros of an alphanumeric number are part of the number
    DATA(record) = create( i_equipment     = 'INB42'
                           i_serial        = 'SN-1001'
                           i_category      = 'EQC0000001'
                           i_superordinate = '00EQ1' ).

    cl_abap_unit_assert=>assert_equals( exp = 'INB42'      act = record-EquipmentNumber ).
    cl_abap_unit_assert=>assert_equals( exp = 'SN-1001'    act = record-SerialNumber ).
    cl_abap_unit_assert=>assert_equals( exp = 'EQC0000001' act = record-EquipmentCategory ).
    cl_abap_unit_assert=>assert_equals( exp = '00EQ1'      act = record-SuperordinateEquipment ).
  ENDMETHOD.


  METHOD full_length_is_kept.
    DATA(record) = create( i_equipment     = '1234567890'
                           i_serial        = '123456789012345678'
                           i_superordinate = '9876543210' ).

    cl_abap_unit_assert=>assert_equals( exp = '1234567890'         act = record-EquipmentNumber ).
    cl_abap_unit_assert=>assert_equals( exp = '123456789012345678' act = record-SerialNumber ).
    cl_abap_unit_assert=>assert_equals( exp = '9876543210'         act = record-SuperordinateEquipment ).
  ENDMETHOD.


  METHOD initial_stays_initial.
    " A missing serial number must not become zeros: the check would not find it
    DATA(record) = create( i_equipment = 'INB42' ).

    cl_abap_unit_assert=>assert_initial( record-SerialNumber ).
    cl_abap_unit_assert=>assert_initial( record-EquipmentCategory ).
    cl_abap_unit_assert=>assert_initial( record-SuperordinateEquipment ).
  ENDMETHOD.


  METHOD both_inputs_are_the_same.
    " The check for a serial number that is used twice compares the stored values
    DATA(short) = create( i_equipment = '42' i_serial = '1001' ).
    DATA(long)  = create( i_equipment = '0000000042' i_serial = '000000000000001001' ).

    cl_abap_unit_assert=>assert_equals( exp = long-EquipmentNumber act = short-EquipmentNumber ).
    cl_abap_unit_assert=>assert_equals( exp = long-SerialNumber    act = short-SerialNumber ).
  ENDMETHOD.


  METHOD correction_gets_the_format.
    DATA processes TYPE STANDARD TABLE OF ZR_PRC_ProcessedObjectTP WITH EMPTY KEY.

    DATA(record) = create( i_equipment = 'INB42' ).
    " Only a record that is not finished can be corrected
    processes = VALUE #( ( UUID                        = '000000000000000000000000000000F1'
                           ExternalProcessedObjectUUID = record-InboundUUID
                           ProcessName                 = zcl_prc_demo_create_equi_proc=>co_process_name
                           State                       = zif_prc_process=>co_start ) ).
    sql_double->insert_test_data( processes ).

    MODIFY ENTITIES OF zr_prc_demo_inboundequipment
           ENTITY InboundEquipment
           UPDATE FIELDS ( SerialNumber SuperordinateEquipment )
           WITH VALUE #( ( InboundUUID            = record-InboundUUID
                           SerialNumber           = '1001'
                           SuperordinateEquipment = '1' ) )
           FAILED DATA(failed).

    cl_abap_unit_assert=>assert_initial( failed ).
    record = read( record-InboundUUID ).
    cl_abap_unit_assert=>assert_equals( exp = '000000000000001001' act = record-SerialNumber ).
    cl_abap_unit_assert=>assert_equals( exp = '0000000001'         act = record-SuperordinateEquipment ).
  ENDMETHOD.


  METHOD create.
    MODIFY ENTITIES OF zr_prc_demo_inboundequipment
           ENTITY InboundEquipment
           CREATE FIELDS ( EquipmentNumber SerialNumber EquipmentCategory SuperordinateEquipment )
           WITH VALUE #( ( %cid                   = 'NEW'
                           EquipmentNumber        = i_equipment
                           SerialNumber           = i_serial
                           EquipmentCategory      = i_category
                           SuperordinateEquipment = i_superordinate ) )
           MAPPED DATA(mapped)
           FAILED DATA(failed).

    cl_abap_unit_assert=>assert_initial( failed ).
    r_record = read( mapped-inboundequipment[ 1 ]-InboundUUID ).
  ENDMETHOD.


  METHOD read.
    READ ENTITIES OF zr_prc_demo_inboundequipment
         ENTITY InboundEquipment ALL FIELDS
         WITH VALUE #( ( InboundUUID = i_uuid ) )
         RESULT DATA(records).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( records ) ).
    r_record = records[ 1 ].
  ENDMETHOD.

ENDCLASS.
