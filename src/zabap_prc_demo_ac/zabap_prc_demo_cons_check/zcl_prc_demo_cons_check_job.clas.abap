"! <p class="shorttext synchronized">Demo: Consistency check run of unreleased contracts</p>
"!
"! Run pattern: selects the service contracts that are not released, restricted
"! by the select options (filter values of the service contract app); the run,
"! creating the processed objects and processing them is done by
"! ZCL_PRC_RUN_JOB. A run always creates its own processed objects - another
"! run must not take over the objects of this one. Open checks of earlier runs
"! stay as they are; the Check action of a contract processes them again.
"!
"! Why a run: a contract can become inconsistent without being changed, when
"! another contract with the same equipment is released. Only a new check of
"! all unreleased contracts finds that.
CLASS zcl_prc_demo_cons_check_job DEFINITION
  PUBLIC
  INHERITING FROM zcl_prc_run_job FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS if_apj_dt_exec_object~get_parameters REDEFINITION.

    "! Application of the runs (Runs app, authorization ZPRC_RUN-ZPRCRUNAPP)
    CONSTANTS co_application_name  TYPE zprc_run_app_name                 VALUE 'DEMO_CONS_CHECK'.
    "! Job template that schedules this job
    CONSTANTS co_job_template_name TYPE zif_prc_run=>ty_job_template_name VALUE 'ZAJT_PRC_DEMO_CONS_CHECK'.

    " Selection names of the job parameters = filter fields of the service contract app.
    " The values are stored in job templates and scheduled jobs - do not change them.
    CONSTANTS: BEGIN OF co_parameter,
                 contract_id      TYPE zif_prc_run=>ty_run_parameter VALUE 'S_CTR',
                 sold_to_party    TYPE zif_prc_run=>ty_run_parameter VALUE 'S_SOLD',
                 ship_to_party    TYPE zif_prc_run=>ty_run_parameter VALUE 'S_SHIP',
                 lifecycle_status TYPE zif_prc_run=>ty_run_parameter VALUE 'S_LIFE',
                 error_status     TYPE zif_prc_run=>ty_run_parameter VALUE 'S_ERR',
               END OF co_parameter.

    METHODS get_application_name_text REDEFINITION.

  PROTECTED SECTION.
    METHODS get_application_name REDEFINITION.
    METHODS get_process          REDEFINITION.
    METHODS select               REDEFINITION.
ENDCLASS.


CLASS zcl_prc_demo_cons_check_job IMPLEMENTATION.

  METHOD if_apj_dt_exec_object~get_parameters.
    " Without a selection the run checks all unreleased contracts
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
        ( selname    = co_parameter-ship_to_party
          kind       = if_apj_dt_exec_object=>select_option
          datatype   = 'C'
          length     = 10
          param_text = 'Ship-to-Party' )
        ( selname        = co_parameter-lifecycle_status
          kind           = if_apj_dt_exec_object=>select_option
          component_type = 'ZPRC_DEMO_LIFECYCLE_STATUS'
          datatype       = 'C'
          length         = 1
          param_text     = 'Lifecycle Status' )
        ( selname        = co_parameter-error_status
          kind           = if_apj_dt_exec_object=>select_option
          component_type = 'ZPRC_DEMO_ERROR_STATUS'
          datatype       = 'C'
          length         = 1
          param_text     = 'Error Status' )
        ( selname    = zif_prc_run=>co_parameter-p_uuid
          kind       = if_apj_dt_exec_object=>parameter
          datatype   = 'C'
          length     = 32
          param_text = 'Run UUID' ) ).
  ENDMETHOD.


  METHOD select.
    " Ranges typed like the fields they select
    DATA contracts        TYPE RANGE OF zprc_demo_srvctr-service_contract_id.
    DATA sold_to_parties  TYPE RANGE OF zprc_demo_srvctr-sold_to_party_id.
    DATA ship_to_parties  TYPE RANGE OF zprc_demo_srvctr-ship_to_party_id.
    DATA lifecycle_states TYPE RANGE OF zprc_demo_srvctr-lifecycle_status.
    DATA error_states     TYPE RANGE OF zprc_demo_srvctr-error_status.

    get_range( EXPORTING i_select_options = i_select_options
                         i_name           = co_parameter-contract_id
               IMPORTING e_range          = contracts ).
    get_range( EXPORTING i_select_options = i_select_options
                         i_name           = co_parameter-sold_to_party
               IMPORTING e_range          = sold_to_parties ).
    get_range( EXPORTING i_select_options = i_select_options
                         i_name           = co_parameter-ship_to_party
               IMPORTING e_range          = ship_to_parties ).
    get_range( EXPORTING i_select_options = i_select_options
                         i_name           = co_parameter-lifecycle_status
               IMPORTING e_range          = lifecycle_states ).
    get_range( EXPORTING i_select_options = i_select_options
                         i_name           = co_parameter-error_status
               IMPORTING e_range          = error_states ).

    " Released contracts are never checked, whatever the filter says
    SELECT FROM zprc_demo_srvctr
      FIELDS service_contract_id, uuid
      WHERE lifecycle_status    <> @zcl_prc_demo_cons_checker=>co_released
        AND service_contract_id IN @contracts
        AND sold_to_party_id    IN @sold_to_parties
        AND ship_to_party_id    IN @ship_to_parties
        AND lifecycle_status    IN @lifecycle_states
        AND error_status        IN @error_states
      INTO TABLE @DATA(selected).

    r_objects = VALUE #( FOR c IN selected ( id   = c-service_contract_id
                                             uuid = c-uuid ) ).
  ENDMETHOD.


  METHOD get_process.
    r_process = VALUE #( name          = zcl_prc_demo_cons_check_proc=>co_process_name
                         factory_class = zcl_prc_demo_cons_check_proc=>co_class_name ).
  ENDMETHOD.


  METHOD get_application_name.
    r_application_name = co_application_name.
  ENDMETHOD.

  METHOD get_application_name_text.
    " Consistency Check of Service Contracts
    MESSAGE s012(zprc_demo_cons_check) INTO r_text.
  ENDMETHOD.

ENDCLASS.
