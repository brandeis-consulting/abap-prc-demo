"! Reads the received record in every step: a correction reaches the next attempt.
CLASS lcl_root DEFINITION INHERITING FROM zcl_prc_transition_handlr_base ABSTRACT.
  PROTECTED SECTION.
    DATA record TYPE ZR_PRC_DEMO_InboundEquipment.

    METHODS get_message_prefix_for_log REDEFINITION.
    METHODS perform_transition REDEFINITION.

    "! The work of the step, on RECORD
    METHODS process_record ABSTRACT RETURNING VALUE(r_new_state) TYPE zif_prc_process=>ty_state
                                    RAISING   zcx_prc_unit_of_work_failed.
ENDCLASS.


CLASS lcl_root IMPLEMENTATION.

  METHOD get_message_prefix_for_log.
    MESSAGE i009(zprc_demo_api_equi) WITH i_processed_object_ext_id INTO DATA(message_prefix) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.

  METHOD perform_transition.
    SELECT SINGLE FROM ZR_PRC_DEMO_InboundEquipment
      FIELDS *
      WHERE InboundUUID = @i_processed_object_ext_uuid
      INTO CORRESPONDING FIELDS OF @record.
    IF sy-subrc <> 0.
      MESSAGE e015(zprc_demo_api_equi) INTO DATA(text) ##NEEDED.
      get_message_handler( )->add_message_from_sy( ).
      RETURN.
    ENDIF.
    r_new_state = process_record( ).
  ENDMETHOD.

ENDCLASS.


"! START -> CREATE_EQUI: checks the data that every equipment needs
CLASS lcl_validate DEFINITION INHERITING FROM lcl_root.
  PROTECTED SECTION.
    METHODS get_success_message REDEFINITION.
    METHODS get_failure_message REDEFINITION.
    METHODS process_record REDEFINITION.
ENDCLASS.


CLASS lcl_validate IMPLEMENTATION.
  METHOD process_record.
    IF record-SerialNumber IS INITIAL.
      MESSAGE e001(zprc_demo_api_equi) INTO DATA(text) ##NEEDED.
      get_message_handler( )->add_message_from_sy( ).
    ENDIF.
  ENDMETHOD.

  METHOD get_failure_message.
    MESSAGE e010(zprc_demo_api_equi) INTO DATA(text) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.

  METHOD get_success_message.
    MESSAGE s002(zprc_demo_api_equi) INTO DATA(text) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.
ENDCLASS.


"! CREATE_EQUI -> LINK_SERIAL: the creation itself is only simulated
CLASS lcl_create_equi DEFINITION INHERITING FROM lcl_root.
  PROTECTED SECTION.
    METHODS get_failure_message REDEFINITION.
    METHODS get_success_message REDEFINITION.
    METHODS process_record REDEFINITION.
ENDCLASS.


CLASS lcl_create_equi IMPLEMENTATION.
  METHOD process_record.
    SELECT SINGLE FROM ZC_PRC_DEMO_EquipmentCategory
      FIELDS Identifier
      WHERE Identifier = @record-EquipmentCategory
      INTO @DATA(category) ##NEEDED.
    IF sy-subrc <> 0.
      MESSAGE e014(zprc_demo_api_equi) WITH |{ record-EquipmentCategory ALPHA = OUT }| INTO DATA(text) ##NEEDED.
      get_message_handler( )->add_message_from_sy( ).
    ENDIF.
  ENDMETHOD.

  METHOD get_failure_message.
    MESSAGE e011(zprc_demo_api_equi) INTO DATA(text) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.

  METHOD get_success_message.
    MESSAGE s004(zprc_demo_api_equi) INTO DATA(text) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.
ENDCLASS.


"! LINK_SERIAL -> CHECK_INSTALL: a serial number belongs to one equipment
CLASS lcl_link_serial DEFINITION INHERITING FROM lcl_root.
  PROTECTED SECTION.
    METHODS get_success_message REDEFINITION.
    METHODS process_record REDEFINITION.
ENDCLASS.


CLASS lcl_link_serial IMPLEMENTATION.
  METHOD process_record.
    " The records are processed in parallel: the lowest equipment number keeps the serial number
    SELECT FROM ZR_PRC_DEMO_InboundEquipment
      FIELDS EquipmentNumber
      WHERE SerialNumber    = @record-SerialNumber
        AND EquipmentNumber < @record-EquipmentNumber
      ORDER BY EquipmentNumber
      INTO @DATA(owner)
      UP TO 1 ROWS.
    ENDSELECT.
    IF sy-subrc = 0.
      MESSAGE e005(zprc_demo_api_equi) WITH |{ record-SerialNumber ALPHA = OUT }| |{ owner ALPHA = OUT }|
              INTO DATA(text) ##NEEDED.
      get_message_handler( )->add_message_from_sy( ).
    ENDIF.
  ENDMETHOD.

  METHOD get_success_message.
    MESSAGE s006(zprc_demo_api_equi) WITH |{ record-SerialNumber ALPHA = OUT }| INTO DATA(text) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.
ENDCLASS.


"! CHECK_INSTALL -> INSTALL_EQUI or FINISHED: the record decides the branch
CLASS lcl_check_install DEFINITION INHERITING FROM lcl_root.
  PROTECTED SECTION.
    METHODS get_success_message REDEFINITION.
    METHODS process_record REDEFINITION.
ENDCLASS.

CLASS lcl_check_install IMPLEMENTATION.
  METHOD process_record.
    r_new_state = COND #( WHEN record-SuperordinateEquipment IS NOT INITIAL
                          THEN zcl_prc_demo_create_equi_proc=>co_install_equi
                          ELSE zif_prc_process=>co_finished ).
  ENDMETHOD.

  METHOD get_success_message.
    IF record-SuperordinateEquipment IS NOT INITIAL.
      MESSAGE s013(zprc_demo_api_equi) INTO DATA(text) ##NEEDED.
    ELSE.
      MESSAGE s012(zprc_demo_api_equi) INTO text ##NEEDED.
    ENDIF.
    r_message = sy_message( ).
  ENDMETHOD.
ENDCLASS.


"! INSTALL_EQUI -> FINISHED
CLASS lcl_install_equi DEFINITION INHERITING FROM lcl_root.
  PROTECTED SECTION.
    METHODS process_record REDEFINITION.
    METHODS get_success_message REDEFINITION.
ENDCLASS.


CLASS lcl_install_equi IMPLEMENTATION.
  METHOD process_record.
    SELECT SINGLE FROM ZI_PRC_DEMO_EquipmentVH
      FIELDS Identifier
      WHERE Identifier = @record-SuperordinateEquipment
      INTO @DATA(superordinate) ##NEEDED.
    IF sy-subrc <> 0.
      MESSAGE e007(zprc_demo_api_equi) WITH |{ record-SuperordinateEquipment ALPHA = OUT }| INTO DATA(text) ##NEEDED.
      get_message_handler( )->add_message_from_sy( ).
    ENDIF.
  ENDMETHOD.

  METHOD get_success_message.
    MESSAGE s008(zprc_demo_api_equi) WITH |{ record-SuperordinateEquipment ALPHA = OUT }| INTO DATA(text) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.
ENDCLASS.
