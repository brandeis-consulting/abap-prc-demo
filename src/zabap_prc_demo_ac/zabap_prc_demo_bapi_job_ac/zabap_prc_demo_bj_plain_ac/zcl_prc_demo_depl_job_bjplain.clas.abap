"! <p class="shorttext synchronized">Deployment descriptor: Demo plain BAPI job</p>
"! BAdI ZAIK_APP_JOB_DEPLOYMENT, filter JOB_CATALOG = ZAJC_PRC_DEMO_BJ_PLAIN_JOB: SU24 values
"! of the application job catalog.
"! Read by installation tools, not used at runtime.
CLASS zcl_prc_demo_depl_job_bjplain DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_aik_app_job_deployment.

ENDCLASS.



CLASS zcl_prc_demo_depl_job_bjplain IMPLEMENTATION.

  METHOD zif_aik_app_job_deployment~get_descriptor.
    " SU24: start authorization (check only); the job checks no further authorization objects
    result-su24 = VALUE #(
      object = `SAJC` name = `ZAJC_PRC_DEMO_BJ_PLAIN_JOB`
      authorizations = VALUE #( ( object = `S_START` okflag = `X` ) ) ).
  ENDMETHOD.

ENDCLASS.

