"! <p class="shorttext synchronized">Deployment descriptor: Demo BAPI in RAP action app</p>
"! BAdI ZAIK_FIORI_APP_DEPLOYMENT, filter SERVICE_BINDING = ZUI_PRC_DEMO_BR_ACTION_O4: SU24 values of the
"! service group (no launchpad app: the demo runs in the preview of the service binding).
"! Read by installation tools, not used at runtime.
CLASS zcl_prc_demo_depl_app_br_act DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_aik_fiori_app_deployment.

ENDCLASS.



CLASS zcl_prc_demo_depl_app_br_act IMPLEMENTATION.

  METHOD zif_aik_fiori_app_deployment~get_descriptor.
    " SU24: start authorization (check only) and the BAPI's own check of ZPRC_PROC in the action
    " precheck; it checks the process name only (activity not checked), display is proposed as
    " the smallest activity
    result-su24 = VALUE #(
      object = `G4BA` name = `ZUI_PRC_DEMO_BR_ACTION_O4`
      authorizations = VALUE #(
        ( object = `S_START` okflag = `X` )
        ( object = `ZPRC_PROC` okflag = `Y` fields = VALUE #(
            ( field = `ACTVT`    values = VALUE #( ( `03` ) ) )
            ( field = `ZPRCNAME` values = VALUE #( ( `DEMO_BAPI_RAP` ) ) ) ) ) ) ).
  ENDMETHOD.

ENDCLASS.

