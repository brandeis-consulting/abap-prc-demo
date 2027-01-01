"! <p class="shorttext synchronized">ABAP-PRC Demo: Job for the billing run</p>
"!
"! Run pattern: selects the released service contracts that are not billed yet; the run, creating
"! the processed objects and processing them is done by ZCL_PRC_RUN_JOB. The approval limit of the
"! run goes into the payload of every object.
CLASS zcl_prc_demo_billing_job DEFINITION
  PUBLIC
  INHERITING FROM zcl_prc_run_job
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS if_apj_dt_exec_object~get_parameters REDEFINITION.

    "! Application of the runs (Runs app, authorization ZPRC_RUN-ZPRCRUNAPP)
    CONSTANTS co_application_name  TYPE zprc_run_app_name                 VALUE 'DEMO_BILLING_RUN'.
    "! Job template that schedules this job
    CONSTANTS co_job_template_name TYPE zif_prc_run=>ty_job_template_name VALUE 'ZAJT_PRC_DEMO_BILLING_RUN'.

    " Used when nothing is entered
    CONSTANTS co_default_approval_limit TYPE i VALUE 1500.

    " Selection names of the job parameters. The values are stored in job templates
    " and scheduled jobs - do not change them.
    CONSTANTS: BEGIN OF co_parameter,
                 contract_id    TYPE zif_prc_run=>ty_run_parameter VALUE 'S_CTR',
                 sold_to_party  TYPE zif_prc_run=>ty_run_parameter VALUE 'S_SOLD',

                 approval_limit TYPE zif_prc_run=>ty_run_parameter VALUE 'P_LIMIT',
               END OF co_parameter.

    METHODS get_application_name_text REDEFINITION.

  PROTECTED SECTION.
    METHODS get_application_name REDEFINITION.
    METHODS get_process          REDEFINITION.
    METHODS select               REDEFINITION.
ENDCLASS.


CLASS zcl_prc_demo_billing_job IMPLEMENTATION.
  METHOD if_apj_dt_exec_object~get_parameters.
    et_parameter_def = VALUE #(
        changeable_ind = abap_true
        ( selname    = co_parameter-contract_id
          kind       = if_apj_dt_exec_object=>select_option
          datatype   = 'C'
          length     = 10
          param_text = 'Service Contract' )
        ( selname    = co_parameter-sold_to_party
          kind       = if_apj_dt_exec_object=>select_option
          datatype   = 'C'
          length     = 10
          param_text = 'Sold-to-Party' )
        ( selname    = co_parameter-approval_limit
          kind       = if_apj_dt_exec_object=>parameter
          datatype   = 'I'
          length     = 10
          param_text = 'Approval Limit (Total per Contract)' )
        ( selname    = zif_prc_run=>co_parameter-p_uuid
          kind       = if_apj_dt_exec_object=>parameter
          datatype   = 'C'
          length     = 32
          param_text = 'Run UUID' ) ).
    et_parameter_val = VALUE #(
        kind   = if_apj_dt_exec_object=>parameter
        sign   = 'I'
        option = 'EQ'
        ( selname = co_parameter-approval_limit low = |{ co_default_approval_limit }| )
    ).
  ENDMETHOD.


  METHOD select.
    " Ranges typed like the fields they select
    DATA contracts       TYPE RANGE OF ZI_PRC_Demo_SrvCtrToBill-ServiceContractID.
    DATA sold_to_parties TYPE RANGE OF ZI_PRC_Demo_SrvCtrToBill-SoldToPartyID.

    get_range( EXPORTING i_select_options = i_select_options
                         i_name           = co_parameter-contract_id
               IMPORTING e_range          = contracts ).
    get_range( EXPORTING i_select_options = i_select_options
                         i_name           = co_parameter-sold_to_party
               IMPORTING e_range          = sold_to_parties ).

    SELECT DISTINCT ServiceContractID, ContractUUID
      FROM ZI_PRC_Demo_SrvCtrToBill
      WHERE ServiceContractID IN @contracts
        AND SoldToPartyID     IN @sold_to_parties
      ORDER BY ServiceContractID, ContractUUID
      INTO TABLE @DATA(selected).

    " The same values for every object of the run
    DATA(payload) = VALUE zcl_prc_demo_billing_proc=>ty_payload(
        approval_limit = VALUE string( i_parameter_values[ name = co_parameter-approval_limit ]-value OPTIONAL )
    ).
    IF payload-approval_limit IS INITIAL.
      payload-approval_limit = co_default_approval_limit.
    ENDIF.
    DATA(payload_json) = zcl_prc_demo_billing_proc=>to_payload( payload ).

    r_objects = VALUE #( FOR s IN selected ( id           = s-ServiceContractID
                                             uuid         = s-ContractUUID
                                             payload_json = payload_json ) ).
  ENDMETHOD.


  METHOD get_process.
    r_process = VALUE #( name          = zcl_prc_demo_billing_proc=>co_process_name
                         factory_class = zcl_prc_demo_billing_proc=>co_class_name ).
  ENDMETHOD.


  METHOD get_application_name.
    r_application_name = co_application_name.
  ENDMETHOD.


  METHOD get_application_name_text.
    " Billing of Service Contracts
    MESSAGE s009(zprc_demo_billing) INTO r_text.
  ENDMETHOD.
ENDCLASS.
