"! <p class="shorttext synchronized">Deployment descriptor: Demo BAPI post-processing (PRC) app</p>
"! BAdI ZAIK_FIORI_APP_DEPLOYMENT, filter SERVICE_BINDING = ZUI_PRC_DEMO_BR_PPPRC_O4: SU24 values of the
"! service group (no launchpad app: the demo runs in the preview of the service binding).
"! Read by installation tools, not used at runtime.
CLASS zcl_prc_demo_depl_app_br_ppprc DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_aik_fiori_app_deployment.

ENDCLASS.



CLASS zcl_prc_demo_depl_app_br_ppprc IMPLEMENTATION.

  METHOD zif_aik_fiori_app_deployment~get_descriptor.
    " SU24: start authorization (check only) and ZPRC_PROC display for process DEMO_BAPI_RAP: the
    " app shows the processes (access control) and the process step calls the BAPI, which checks
    " the process name only
    result-su24 = VALUE #(
      object = `G4BA` name = `ZUI_PRC_DEMO_BR_PPPRC_O4`
      authorizations = VALUE #(
        ( object = `S_START` okflag = `X` )
        ( object = `ZPRC_PROC` okflag = `Y` fields = VALUE #(
            ( field = `ACTVT`    values = VALUE #( ( `03` ) ) )
            ( field = `ZPRCNAME` values = VALUE #( ( `DEMO_BAPI_RAP` ) ) ) ) ) ) ).
  ENDMETHOD.

ENDCLASS.

