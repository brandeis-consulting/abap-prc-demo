"! <p class="shorttext synchronized">ABAP-PRC Demo: Job for the billing run</p>
"!
"! Run pattern: selects the released service contracts that are not billed yet;
"! the run, creating the processed objects and processing them is done by
"! ZCL_PRC_RUN_JOB. The approval limit of the run goes into the payload of
"! every object.
CLASS zcl_prc_demo_billing_job DEFINITION
  PUBLIC
  INHERITING FROM zcl_prc_run_job FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS if_apj_dt_exec_object~get_parameters REDEFINITION.

    "! Application of the runs (Runs app, authorization ZPRC_RUN-ZPRCRUNAPP)
    CONSTANTS co_application_name TYPE zprc_run_app_name VALUE 'DEMO_BILLING_RUN'.

    "! With the demo data some contracts are above this limit and some below
    CONSTANTS co_default_limit TYPE i VALUE 1500.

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
    " Without a selection the run bills all released contracts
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
    et_parameter_val = VALUE #( ( selname = co_parameter-approval_limit
                                  kind    = if_apj_dt_exec_object=>parameter
                                  sign    = 'I'
                                  option  = 'EQ'
                                  low     = |{ co_default_limit }| ) ).
  ENDMETHOD.


  METHOD select.
    " Ranges typed like the fields they select
    DATA contracts       TYPE RANGE OF zprc_demo_srvctr-service_contract_id.
    DATA sold_to_parties TYPE RANGE OF zprc_demo_srvctr-sold_to_party_id.

    get_range( EXPORTING i_select_options = i_select_options
                         i_name           = co_parameter-contract_id
               IMPORTING e_range          = contracts ).
    get_range( EXPORTING i_select_options = i_select_options
                         i_name           = co_parameter-sold_to_party
               IMPORTING e_range          = sold_to_parties ).

    DATA(limit) = VALUE #( i_parameter_values[ name = co_parameter-approval_limit ] OPTIONAL ).
    DATA(payload_json) = zcl_prc_demo_billing_proc=>to_payload(
                             VALUE #( approval_limit = COND #( WHEN limit-value IS INITIAL
                                                               THEN co_default_limit
                                                               ELSE limit-value ) ) ).

    " Only released contracts are billed, and each of them once
    SELECT FROM zprc_demo_srvctr AS contract
      FIELDS contract~service_contract_id, contract~uuid
      WHERE contract~lifecycle_status    =  @zcl_prc_demo_cons_checker=>co_released
        AND contract~service_contract_id IN @contracts
        AND contract~sold_to_party_id    IN @sold_to_parties
        AND NOT EXISTS ( SELECT contract_uuid FROM zprc_demo_billed
                           WHERE contract_uuid = contract~uuid )
      ORDER BY contract~service_contract_id
      INTO TABLE @DATA(selected).

    r_objects = VALUE #( FOR s IN selected ( id           = s-service_contract_id
                                             uuid         = s-uuid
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
