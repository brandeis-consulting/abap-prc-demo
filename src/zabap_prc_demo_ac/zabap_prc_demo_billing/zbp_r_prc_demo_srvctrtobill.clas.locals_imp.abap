CLASS lhc_service_contract_to_bill DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR ServiceContractToBill RESULT result.

    METHODS startBillingRun FOR MODIFY
      IMPORTING keys FOR ACTION ServiceContractToBill~startBillingRun RESULT result.
ENDCLASS.


CLASS lhc_service_contract_to_bill IMPLEMENTATION.
  METHOD get_global_authorizations.
    " The authorization to start a run (ZPRC_RUN) is checked by ABAP-PRC
    CLEAR result.
  ENDMETHOD.


  METHOD startBillingRun.
    DATA messages TYPE zcl_prc_run_initiator=>tt_messages.

    DATA(job_name) = |Service Contract Billing Run - { cl_abap_context_info=>get_system_date( ) }, |
                  && |{ cl_abap_context_info=>get_system_time( ) } - { cl_abap_context_info=>get_user_technical_name( ) }|.

    " Filter values of the list report; without a selection the run bills all contracts of the list
    DATA(run_uuid) = zcl_prc_run_initiator=>get_instance( )->schedule_run(
      EXPORTING
        i_selection_json    = keys[ 1 ]-%param-selectOptions
        i_parameters        = VALUE #( ( name  = zcl_prc_demo_billing_job=>co_parameter-approval_limit
                                         value = |{ keys[ 1 ]-%param-ApprovalLimit }| ) )
        i_application_name  = zcl_prc_demo_billing_job=>co_application_name
        i_job_name          = job_name
        i_job_template_name = zcl_prc_demo_billing_job=>co_job_template_name
      IMPORTING
        e_messages          = messages ).

    " Run rejected (e.g. unknown parameter): show the reasons, no run is created
    IF run_uuid IS INITIAL.
      APPEND VALUE #( %cid = keys[ 1 ]-%cid ) TO failed-servicecontracttobill.
      LOOP AT messages INTO DATA(message).
        APPEND VALUE #( %cid = keys[ 1 ]-%cid
                        %msg = message ) TO reported-servicecontracttobill.
      ENDLOOP.
      RETURN.
    ENDIF.

    " No success message: the UI opens the Runs app with the returned run UUID
    APPEND VALUE #( %cid           = keys[ 1 ]-%cid
                    %param-runUUID = run_uuid ) TO result.
  ENDMETHOD.
ENDCLASS.
