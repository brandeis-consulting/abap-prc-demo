"! <p class="shorttext synchronized">ABAP-PRC Demo: Process state of inbound equipment</p>
"!
"! Virtual elements ProcessState with its text, ProcessMessage and ProcessCriticality of
"! ZC_PRC_DEMO_InboundEquipment, read from the processed object of the record.
"! A user without ZPRC_PROC 03 for the process sees them empty.
CLASS zcl_prc_demo_inboundequi_state DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_sadl_exit_calc_element_read.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_prc_demo_inboundequi_state IMPLEMENTATION.

  METHOD if_sadl_exit_calc_element_read~get_calculation_info.
    et_requested_orig_elements = VALUE #( ( `INBOUNDUUID` ) ).
  ENDMETHOD.


  METHOD if_sadl_exit_calc_element_read~calculate.
    DATA records TYPE STANDARD TABLE OF ZC_PRC_DEMO_InboundEquipment WITH EMPTY KEY.

    records = CORRESPONDING #( it_original_data ).
    CHECK records IS NOT INITIAL.

    SELECT FROM zr_prc_processedobjecttp
      FIELDS ExternalProcessedObjectUUID, FactoryClassName, State, MessageText, MessageSeverityCode
      FOR ALL ENTRIES IN @records
      WHERE ExternalProcessedObjectUUID = @records-InboundUUID
        AND ProcessName                 = @zcl_prc_demo_create_equi_proc=>co_process_name
      INTO TABLE @DATA(processes).

    " The text comes from ABAP-PRC, like in its own apps
    TYPES: BEGIN OF ty_state_text,
             StateText TYPE c LENGTH 60,
           END OF ty_state_text.
    DATA state_texts TYPE STANDARD TABLE OF ty_state_text WITH EMPTY KEY.
    DO lines( processes ) TIMES.
      APPEND INITIAL LINE TO state_texts.
    ENDDO.
    NEW zcl_prc_name_text( )->if_sadl_exit_calc_element_read~calculate(
      EXPORTING it_original_data           = processes
                it_requested_calc_elements = VALUE #( ( `STATETEXT` ) )
      CHANGING  ct_calculated_data         = state_texts ).

    LOOP AT records ASSIGNING FIELD-SYMBOL(<record>).
      READ TABLE processes INTO DATA(process)
           WITH KEY ExternalProcessedObjectUUID = <record>-InboundUUID.
      IF sy-subrc = 0.
        <record>-ProcessStateText   = state_texts[ sy-tabix ]-StateText.
        <record>-ProcessState       = process-State.
        <record>-ProcessMessage     = process-MessageText.
        <record>-ProcessCriticality = process-MessageSeverityCode.
      ENDIF.
    ENDLOOP.

    ct_calculated_data = CORRESPONDING #( records ).
  ENDMETHOD.

ENDCLASS.
