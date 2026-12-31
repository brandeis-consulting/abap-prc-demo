CLASS ltc_process DEFINITION DEFERRED.
CLASS zcl_prc_demo_idoc_inbound DEFINITION LOCAL FRIENDS ltc_process.

"! The status of the IDoc says whether it was received, not whether its data is right.
"! Tested up to the save; the save would register processed objects.
CLASS ltc_process DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS co_first  TYPE edidc-docnum VALUE '0000000000000041'.
    CONSTANTS co_second TYPE edidc-docnum VALUE '0000000000000042'.

    CLASS-DATA sql_double TYPE REF TO if_osql_test_environment.
    DATA data   TYPE zcl_prc_demo_idoc_inbound=>tt_data.
    DATA result TYPE bdwf_param-result.
    DATA status TYPE zcl_prc_demo_idoc_inbound=>tt_status.
    DATA return TYPE zcl_prc_demo_idoc_inbound=>tt_return.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    METHODS idoc_is_stored             FOR TESTING.
    METHODS wrong_data_is_stored_too   FOR TESTING.
    METHODS no_equipment_is_an_error   FOR TESTING.
    METHODS every_idoc_has_its_status  FOR TESTING.
    METHODS segments_of_own_idoc_only  FOR TESTING.

    METHODS given_segment IMPORTING i_idoc    TYPE edidc-docnum DEFAULT co_first
                                    i_segment TYPE z1prc_demo_equipment
                                    i_name    TYPE edidd-segnam DEFAULT zcl_prc_demo_idoc_inbound=>co_segment.
    METHODS process IMPORTING i_second TYPE abap_bool DEFAULT abap_false.
ENDCLASS.


CLASS ltc_process IMPLEMENTATION.

  METHOD class_setup.
    " The view too: an IDoc number that is already stored is looked up there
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


  METHOD idoc_is_stored.
    given_segment( i_segment = VALUE #( equipment_number = 'IDOC000001' serial_number = 'SN-1' ) ).
    given_segment( i_segment = VALUE #( equipment_number = 'IDOC000002' serial_number = 'SN-2' ) ).
    process( ).

    cl_abap_unit_assert=>assert_initial( result ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( status ) ).
    cl_abap_unit_assert=>assert_equals( exp = co_first act = status[ 1 ]-docnum ).
    cl_abap_unit_assert=>assert_equals( exp = '53' act = status[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = '2' act = status[ 1 ]-msgv1 msg = 'Number of equipment' ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcl_prc_demo_idoc_inbound=>tt_return(
                                                  ( wf_param = 'Processed_IDOCs' doc_number = co_first ) )
                                        act = return ).
  ENDMETHOD.


  METHOD wrong_data_is_stored_too.
    " Serial number missing: found by the process and corrected in the app
    given_segment( i_segment = VALUE #( equipment_number = 'IDOC000001' ) ).
    process( ).
    cl_abap_unit_assert=>assert_equals( exp = '53' act = status[ 1 ]-status ).
  ENDMETHOD.


  METHOD no_equipment_is_an_error.
    given_segment( i_segment = VALUE #( equipment_number = 'IDOC000001' )
                   i_name    = 'E1OTHER' ).
    process( ).

    cl_abap_unit_assert=>assert_equals( exp = '99999' act = result ).
    cl_abap_unit_assert=>assert_equals( exp = '51' act = status[ 1 ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = 'E' act = status[ 1 ]-msgty ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE zcl_prc_demo_idoc_inbound=>tt_return(
                                                  ( wf_param = 'Error_IDOCs' doc_number = co_first ) )
                                        act = return ).
  ENDMETHOD.


  METHOD every_idoc_has_its_status.
    " One wrong IDoc of a package does not stop the others
    given_segment( i_idoc    = co_second
                   i_segment = VALUE #( equipment_number = 'IDOC000002' ) ).
    process( abap_true ).

    cl_abap_unit_assert=>assert_equals( exp = 2 act = lines( status ) ).
    cl_abap_unit_assert=>assert_equals( exp = '51' act = status[ docnum = co_first ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = '53' act = status[ docnum = co_second ]-status ).
    cl_abap_unit_assert=>assert_equals( exp = '99999' act = result ).
  ENDMETHOD.


  METHOD segments_of_own_idoc_only.
    given_segment( i_segment = VALUE #( equipment_number        = 'IDOC000001'
                                        serial_number           = 'SN-1'
                                        equipment_category      = 'EQC0000001'
                                        superordinate_equipment = '1' ) ).
    given_segment( i_idoc    = co_second
                   i_segment = VALUE #( equipment_number = 'IDOC000002' ) ).

    cl_abap_unit_assert=>assert_equals(
        exp = VALUE zcl_prc_demo_inboundequi=>tt_equipment( ( equipment_number        = 'IDOC000001'
                                                              serial_number           = 'SN-1'
                                                              equipment_category      = 'EQC0000001'
                                                              superordinate_equipment = '1' ) )
        act = zcl_prc_demo_idoc_inbound=>get_equipment( i_idoc_number = co_first
                                                        i_data        = data ) ).
  ENDMETHOD.


  METHOD given_segment.
    APPEND VALUE #( docnum = i_idoc segnam = i_name sdata = i_segment ) TO data.
  ENDMETHOD.


  METHOD process.
    DATA control TYPE zcl_prc_demo_idoc_inbound=>tt_control.
    control = VALUE #( ( docnum = co_first sndprn = 'TEST' ) ).
    IF i_second = abap_true.
      APPEND VALUE #( docnum = co_second sndprn = 'TEST' ) TO control.
    ENDIF.
    zcl_prc_demo_idoc_inbound=>process( EXPORTING i_control = control
                                                  i_data    = data
                                        IMPORTING e_result  = result
                                                  e_status  = status
                                                  e_return  = return ).
  ENDMETHOD.

ENDCLASS.
