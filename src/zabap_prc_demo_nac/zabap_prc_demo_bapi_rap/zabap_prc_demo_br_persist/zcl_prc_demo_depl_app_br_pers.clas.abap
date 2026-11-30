"! <p class="shorttext synchronized">Deployment descriptor: Demo BAPI persistence app</p>
"! BAdI ZAIK_FIORI_APP_DEPLOYMENT, filter SERVICE_BINDING = ZUI_PRC_DEMO_BR_PERSIST_O4: SU24 values of the
"! service group (no launchpad app: the demo runs in the preview of the service binding).
"! Read by installation tools, not used at runtime.
CLASS zcl_prc_demo_depl_app_br_pers DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_aik_fiori_app_deployment.

ENDCLASS.



CLASS zcl_prc_demo_depl_app_br_pers IMPLEMENTATION.

  METHOD zif_aik_fiori_app_deployment~get_descriptor.
    " SU24: start authorization (check only); the BAPI's check of ZPRC_PROC is disabled in the save
    " (authorization context of the BO), the app checks no further authorization objects
    result-su24 = VALUE #(
      object = `G4BA` name = `ZUI_PRC_DEMO_BR_PERSIST_O4`
      authorizations = VALUE #( ( object = `S_START` okflag = `X` ) ) ).
  ENDMETHOD.

ENDCLASS.

