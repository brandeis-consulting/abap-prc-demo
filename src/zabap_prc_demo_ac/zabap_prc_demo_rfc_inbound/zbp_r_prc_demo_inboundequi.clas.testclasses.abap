"! Restricts the authorizations of the current user in the test session
CLASS lcl_auth DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    "! A processed object with this DoNotProcessBefore waits
    CONSTANTS co_future TYPE zr_prc_processedobjecttp-DoNotProcessBefore VALUE '20991231000000'.

    "! The processed objects of this demo can be seen, but not resumed (no ZPRC_PROC 16)
    CLASS-METHODS display_only RAISING cx_static_check.
    CLASS-METHODS reset.
ENDCLASS.


CLASS lcl_auth IMPLEMENTATION.

  METHOD display_only.
    DATA(authorization) = VALUE cl_aunit_auth_check_types_def=>authorization(
        ( fieldname = 'ZPRCNAME' fieldvalues = VALUE #( ( lower_value = zcl_prc_demo_create_equi_proc=>co_process_name ) ) )
        ( fieldname = 'ACTVT'    fieldvalues = VALUE #( ( lower_value = '03' ) ) ) ).
    DATA(auth_objset) = cl_aunit_authority_check=>create_auth_object_set(
        VALUE #( ( role_authorizations = VALUE #( ( object = 'ZPRC_PROC' authorizations = VALUE #( ( authorization ) ) ) )
                   users               = VALUE #( ( sy-uname ) ) ) ) ).
    cl_aunit_authority_check=>get_controller( )->restrict_authorizations_to( auth_objset ).
  ENDMETHOD.


  METHOD reset.
    cl_aunit_authority_check=>get_controller( )->reset( ).
  ENDMETHOD.

ENDCLASS.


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


"! What GET PERMISSIONS of ABAP-PRC answers for resumeProcessing. An own action that
"! delegates to it has to know these defaults: allowed and unknown look the same.
CLASS ltc_prc_permissions DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS co_object TYPE sysuuid_x16 VALUE '000000000000000000000000000000F1'.
    CLASS-DATA sql_double TYPE REF TO if_osql_test_environment.
    DATA permissions TYPE STRUCTURE FOR PERMISSIONS RESULT ZR_PRC_ProcessedObjectTP.
    DATA failed      TYPE RESPONSE FOR FAILED ZR_PRC_ProcessedObjectTP.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    METHODS allowed_has_no_entry       FOR TESTING.
    METHODS finished_is_disabled       FOR TESTING.
    METHODS waiting_is_disabled        FOR TESTING.
    METHODS no_authorization           FOR TESTING RAISING cx_static_check.
    METHODS unknown_is_only_in_failed  FOR TESTING.
    METHODS not_requested_has_no_entry FOR TESTING.

    METHODS given IMPORTING i_state TYPE zprc_state
                            i_wait  TYPE abap_bool DEFAULT abap_false.
    METHODS ask IMPORTING i_requested TYPE abap_bool DEFAULT abap_true.
ENDCLASS.


CLASS ltc_prc_permissions IMPLEMENTATION.

  METHOD class_setup.
    sql_double = cl_osql_test_environment=>create( VALUE #( ( 'ZR_PRC_PROCESSEDOBJECTTP' ) ) ).
  ENDMETHOD.


  METHOD class_teardown.
    sql_double->destroy( ).
  ENDMETHOD.


  METHOD setup.
    sql_double->clear_doubles( ).
  ENDMETHOD.


  METHOD teardown.
    lcl_auth=>reset( ).
  ENDMETHOD.


  METHOD allowed_has_no_entry.
    given( zif_prc_process=>co_start ).
    ask( ).
    cl_abap_unit_assert=>assert_initial( permissions-instances ).
    cl_abap_unit_assert=>assert_initial( failed ).
  ENDMETHOD.


  METHOD finished_is_disabled.
    given( zif_prc_process=>co_finished ).
    ask( ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>perm-o-disabled
                                        act = permissions-instances[ 1 ]-%action-resumeProcessing ).
  ENDMETHOD.


  METHOD waiting_is_disabled.
    given( i_state = zif_prc_process=>co_start i_wait = abap_true ).
    ask( ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>perm-o-disabled
                                        act = permissions-instances[ 1 ]-%action-resumeProcessing ).
  ENDMETHOD.


  METHOD no_authorization.
    given( zif_prc_process=>co_start ).
    lcl_auth=>display_only( ).
    ask( ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>perm-o-unauthorized
                                        act = permissions-instances[ 1 ]-%action-resumeProcessing ).
  ENDMETHOD.


  METHOD unknown_is_only_in_failed.
    " No object with this key, or the user may not see it
    ask( ).
    cl_abap_unit_assert=>assert_initial( permissions-instances ).
    cl_abap_unit_assert=>assert_equals( exp = co_object act = failed-processedobject[ 1 ]-uuid ).
  ENDMETHOD.


  METHOD not_requested_has_no_entry.
    " Even if it is not allowed
    given( zif_prc_process=>co_finished ).
    ask( abap_false ).
    cl_abap_unit_assert=>assert_initial( permissions-instances ).
    cl_abap_unit_assert=>assert_initial( failed ).
  ENDMETHOD.


  METHOD given.
    DATA objects TYPE STANDARD TABLE OF ZR_PRC_ProcessedObjectTP WITH EMPTY KEY.
    objects = VALUE #( ( UUID               = co_object
                         ProcessName        = zcl_prc_demo_create_equi_proc=>co_process_name
                         State              = i_state
                         DoNotProcessBefore = COND #( WHEN i_wait = abap_true THEN lcl_auth=>co_future ) ) ).
    sql_double->insert_test_data( objects ).
  ENDMETHOD.


  METHOD ask.
    DATA requested TYPE STRUCTURE FOR PERMISSIONS REQUEST ZR_PRC_ProcessedObjectTP.
    IF i_requested = abap_true.
      requested-%action-resumeProcessing = if_abap_behv=>mk-on.
    ENDIF.
    GET PERMISSIONS ENTITY ZR_PRC_ProcessedObjectTP
        FROM VALUE #( ( %key-uuid = co_object ) )
        REQUEST requested
        RESULT permissions
        FAILED failed
        REPORTED DATA(reported) ##NEEDED.
  ENDMETHOD.

ENDCLASS.


"! The action resumeProcess of the record: ABAP-PRC decides, the draft is the only own rule
CLASS ltc_resume DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CONSTANTS co_record   TYPE sysuuid_x16 VALUE '000000000000000000000000000000A1'.
    CONSTANTS co_first    TYPE sysuuid_x16 VALUE '000000000000000000000000000000F1'.
    CONSTANTS co_second   TYPE sysuuid_x16 VALUE '000000000000000000000000000000F2'.
    CLASS-DATA sql_double TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    METHODS open_can_be_resumed       FOR TESTING.
    METHODS finished_is_disabled      FOR TESTING.
    METHODS waiting_is_disabled       FOR TESTING.
    METHODS without_authorization     FOR TESTING RAISING cx_static_check.
    METHODS without_processed_object  FOR TESTING.
    METHODS draft_is_disabled         FOR TESTING.
    METHODS one_of_several_is_enough  FOR TESTING.
    METHODS resume_reaches_prc        FOR TESTING.
    METHODS resume_only_the_resumable FOR TESTING.

    METHODS given IMPORTING i_uuid  TYPE sysuuid_x16 DEFAULT co_first
                            i_state TYPE zprc_state DEFAULT zif_prc_process=>co_start
                            i_wait  TYPE abap_bool DEFAULT abap_false.
    METHODS permission IMPORTING i_draft             TYPE abap_bool DEFAULT abap_false
                       RETURNING VALUE(r_permission) TYPE if_abap_behv=>t_xflag.
    METHODS resume RETURNING VALUE(r_cause) TYPE if_abap_behv=>t_fail_cause.
    METHODS retry_count IMPORTING i_uuid         TYPE sysuuid_x16
                        RETURNING VALUE(r_count) TYPE i.
ENDCLASS.


CLASS ltc_resume IMPLEMENTATION.

  METHOD class_setup.
    sql_double = cl_osql_test_environment=>create( VALUE #( ( 'ZR_PRC_DEMO_INBOUNDEQUIPMENT' )
                                                            ( 'ZPRC_DEMO_EQIN_D' )
                                                            ( 'ZR_PRC_PROCESSEDOBJECTTP' ) ) ).
  ENDMETHOD.


  METHOD class_teardown.
    sql_double->destroy( ).
  ENDMETHOD.


  METHOD setup.
    DATA records TYPE STANDARD TABLE OF zr_prc_demo_inboundequipment WITH EMPTY KEY.

    sql_double->clear_doubles( ).
    records = VALUE #( ( InboundUUID = co_record EquipmentNumber = 'INB42' ) ).
    sql_double->insert_test_data( records ).
  ENDMETHOD.


  METHOD teardown.
    ROLLBACK ENTITIES.
    lcl_auth=>reset( ).
  ENDMETHOD.


  METHOD open_can_be_resumed.
    given( ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>perm-o-enabled act = permission( ) ).
  ENDMETHOD.


  METHOD finished_is_disabled.
    given( i_state = zif_prc_process=>co_finished ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>perm-o-disabled act = permission( ) ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>cause-disabled act = resume( ) ).
  ENDMETHOD.


  METHOD waiting_is_disabled.
    given( i_wait = abap_true ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>perm-o-disabled act = permission( ) ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>cause-disabled act = resume( ) ).
  ENDMETHOD.


  METHOD without_authorization.
    given( ).
    lcl_auth=>display_only( ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>perm-o-unauthorized act = permission( ) ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>cause-unauthorized act = resume( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = retry_count( co_first ) ).
  ENDMETHOD.


  METHOD without_processed_object.
    " The same for an object the user may not see
    cl_abap_unit_assert=>assert_not_initial( permission( ) ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>cause-unauthorized act = resume( ) ).
  ENDMETHOD.


  METHOD draft_is_disabled.
    given( ).
    MODIFY ENTITIES OF zr_prc_demo_inboundequipment
           ENTITY InboundEquipment
           EXECUTE Edit FROM VALUE #( ( %cid = 'EDIT' InboundUUID = co_record ) )
           FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed ).

    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>perm-o-disabled
                                        act = permission( abap_true ) ).
  ENDMETHOD.


  METHOD one_of_several_is_enough.
    given( i_uuid = co_first i_state = zif_prc_process=>co_finished ).
    given( i_uuid = co_second ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>perm-o-enabled act = permission( ) ).
  ENDMETHOD.


  METHOD resume_reaches_prc.
    given( ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>cause-unspecific act = resume( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0 act = retry_count( co_first ) ).
  ENDMETHOD.


  METHOD resume_only_the_resumable.
    given( i_uuid = co_first i_wait = abap_true ).
    given( i_uuid = co_second ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>cause-unspecific act = resume( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 3 act = retry_count( co_first ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0 act = retry_count( co_second ) ).
  ENDMETHOD.


  METHOD given.
    DATA objects TYPE STANDARD TABLE OF ZR_PRC_ProcessedObjectTP WITH EMPTY KEY.
    objects = VALUE #( ( UUID                        = i_uuid
                         ExternalProcessedObjectUUID = co_record
                         ProcessName                 = zcl_prc_demo_create_equi_proc=>co_process_name
                         State                       = i_state
                         RetryCount                  = 3
                         DoNotProcessBefore          = COND #( WHEN i_wait = abap_true THEN lcl_auth=>co_future ) ) ).
    sql_double->insert_test_data( objects ).
  ENDMETHOD.


  METHOD permission.
    GET PERMISSIONS ENTITY zr_prc_demo_inboundequipment
        FROM VALUE #( ( InboundUUID = co_record
                         %is_draft   = COND #( WHEN i_draft = abap_true THEN if_abap_behv=>mk-on ) ) )
        REQUEST VALUE #( %action-resumeProcess = if_abap_behv=>mk-on )
        RESULT DATA(permissions)
        FAILED DATA(failed)
        REPORTED DATA(reported) ##NEEDED.
    cl_abap_unit_assert=>assert_initial( failed ).
    r_permission = VALUE #( permissions-instances[ 1 ]-%action-resumeProcess OPTIONAL ).
  ENDMETHOD.


  METHOD resume.
    MODIFY ENTITIES OF zr_prc_demo_inboundequipment
           ENTITY InboundEquipment
           EXECUTE resumeProcess FROM VALUE #( ( InboundUUID = co_record ) )
           FAILED DATA(failed)
           REPORTED DATA(reported).
    r_cause = VALUE #( failed-inboundequipment[ 1 ]-%fail-cause OPTIONAL ).
    IF failed IS INITIAL.
      cl_abap_unit_assert=>assert_equals( exp = if_abap_behv_message=>severity-success
                                          act = reported-inboundequipment[ 1 ]-%msg->m_severity ).
    ENDIF.
  ENDMETHOD.


  METHOD retry_count.
    READ ENTITIES OF ZR_PRC_ProcessedObjectTP
         ENTITY ProcessedObject FIELDS ( RetryCount )
         WITH VALUE #( ( UUID = i_uuid ) )
         RESULT DATA(objects).
    r_count = objects[ 1 ]-RetryCount.
  ENDMETHOD.

ENDCLASS.
