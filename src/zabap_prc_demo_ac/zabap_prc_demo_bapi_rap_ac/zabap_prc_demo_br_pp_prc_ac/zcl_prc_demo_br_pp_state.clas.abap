"! <p class="shorttext synchronized">BAPI &amp; RAP 4: Process state (virtual element)</p>
"!
"! Calculates ProcessState with its text, ProcessMessage and ProcessCriticality of
"! ZC_PRC_DEMO_BR_PpPrc from the latest PRC process started for the order.
"! The object page shows all processes via the association _ProcessedObject.
CLASS zcl_prc_demo_br_pp_state DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_sadl_exit_calc_element_read.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_prc_demo_br_pp_state IMPLEMENTATION.

  METHOD if_sadl_exit_calc_element_read~get_calculation_info.
    et_requested_orig_elements = VALUE #( ( `ORDERUUID` ) ).
  ENDMETHOD.


  METHOD if_sadl_exit_calc_element_read~calculate.
    TYPES tt_uuids TYPE SORTED TABLE OF sysuuid_x16 WITH UNIQUE KEY table_line.
    DATA uuids TYPE tt_uuids.

    LOOP AT it_original_data ASSIGNING FIELD-SYMBOL(<original>).
      ASSIGN COMPONENT 'ORDERUUID' OF STRUCTURE <original> TO FIELD-SYMBOL(<uuid>).
      IF sy-subrc = 0.
        INSERT CONV sysuuid_x16( <uuid> ) INTO TABLE uuids.
      ENDIF.
    ENDLOOP.
    CHECK uuids IS NOT INITIAL.

    " Latest process first
    SELECT FROM zr_prc_processedobjecttp AS object
             LEFT OUTER JOIN zc_prc_processedstep AS step ON step~StepUUID = object~LatestStepUUID
      FIELDS object~ExternalProcessedObjectUUID, object~FactoryClassName, object~State,
             object~MessageText, object~MessageSeverityCode, object~CreatedAt,
             step~MessageClass, step~MessageNumber,
             step~MessageVariable1, step~MessageVariable2, step~MessageVariable3, step~MessageVariable4
      FOR ALL ENTRIES IN @uuids
      WHERE object~ExternalProcessedObjectUUID = @uuids-table_line
        AND object~ProcessName                 = 'DEMO_BAPI_RAP'
      INTO TABLE @DATA(processes).
    SORT processes BY ExternalProcessedObjectUUID ASCENDING CreatedAt DESCENDING.

    " MessageText is stored in the language of the processing user: show the message in the logon
    " language. A free text (SY/499, or no message class) is shown as stored.
    LOOP AT processes ASSIGNING FIELD-SYMBOL(<process>).
      IF     <process>-MessageClass IS NOT INITIAL
         AND NOT ( <process>-MessageClass = 'SY' AND <process>-MessageNumber = '499' ).
        MESSAGE ID <process>-MessageClass TYPE 'I' NUMBER <process>-MessageNumber
                WITH <process>-MessageVariable1 <process>-MessageVariable2
                     <process>-MessageVariable3 <process>-MessageVariable4
                INTO <process>-MessageText.
      ENDIF.
    ENDLOOP.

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

    LOOP AT ct_calculated_data ASSIGNING FIELD-SYMBOL(<calculated>).
      DATA(index) = sy-tabix.
      ASSIGN it_original_data[ index ] TO <original>.
      ASSIGN COMPONENT 'ORDERUUID' OF STRUCTURE <original> TO <uuid>.
      CHECK <uuid> IS ASSIGNED.

      READ TABLE processes INTO DATA(process)
           WITH KEY ExternalProcessedObjectUUID = <uuid> BINARY SEARCH.
      IF sy-subrc = 0.
        DATA(state_text) = state_texts[ sy-tabix ]-StateText.
        ASSIGN COMPONENT 'PROCESSSTATETEXT'   OF STRUCTURE <calculated> TO FIELD-SYMBOL(<state_text>).
        ASSIGN COMPONENT 'PROCESSSTATE'       OF STRUCTURE <calculated> TO FIELD-SYMBOL(<state>).
        ASSIGN COMPONENT 'PROCESSMESSAGE'     OF STRUCTURE <calculated> TO FIELD-SYMBOL(<message>).
        ASSIGN COMPONENT 'PROCESSCRITICALITY' OF STRUCTURE <calculated> TO FIELD-SYMBOL(<criticality>).
        IF <state> IS ASSIGNED.
          <state> = process-State.
        ENDIF.
        IF <state_text> IS ASSIGNED.
          <state_text> = state_text.
        ENDIF.
        IF <message> IS ASSIGNED.
          <message> = process-MessageText.
        ENDIF.
        IF <criticality> IS ASSIGNED.
          <criticality> = process-MessageSeverityCode.
        ENDIF.
        UNASSIGN: <state>, <state_text>, <message>, <criticality>.
      ENDIF.
      UNASSIGN <uuid>.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
