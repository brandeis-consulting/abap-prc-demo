FUNCTION z_prc_demo_idoc_input_equi.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(INPUT_METHOD) TYPE  BDWFAP_PAR-INPUTMETHD
*"     VALUE(MASS_PROCESSING) TYPE  BDWFAP_PAR-MASS_PROC
*"  EXPORTING
*"     VALUE(WORKFLOW_RESULT) TYPE  BDWF_PARAM-RESULT
*"     VALUE(APPLICATION_VARIABLE) TYPE  BDWF_PARAM-APPL_VAR
*"     VALUE(IN_UPDATE_TASK) TYPE  BDWFAP_PAR-UPDATETASK
*"     VALUE(CALL_TRANSACTION_DONE) TYPE  BDWFAP_PAR-CALLTRANS
*"  TABLES
*"      IDOC_CONTRL STRUCTURE  EDIDC
*"      IDOC_DATA STRUCTURE  EDIDD
*"      IDOC_STATUS STRUCTURE  BDIDOCSTAT
*"      RETURN_VARIABLES STRUCTURE  BDWFRETVAR
*"      SERIALIZATION_INFO STRUCTURE  BDI_SER
*"  EXCEPTIONS
*"      WRONG_FUNCTION_CALLED
*"----------------------------------------------------------------------
  " Inbound function module of the message type ZPRC_DEMO_EQUIPMENT. The interface
  " is given by SAP. No COMMIT WORK here: the IDoc processing commits.
  CLEAR: workflow_result, application_variable, in_update_task, call_transaction_done.

  LOOP AT idoc_contrl TRANSPORTING NO FIELDS
       WHERE mestyp <> zcl_prc_demo_idoc_inbound=>co_message_type.
    RAISE wrong_function_called.
  ENDLOOP.

  zcl_prc_demo_idoc_inbound=>process( EXPORTING i_control = idoc_contrl[]
                                                i_data    = idoc_data[]
                                      IMPORTING e_result  = workflow_result
                                                e_status  = idoc_status[]
                                                e_return  = return_variables[] ).
ENDFUNCTION.
