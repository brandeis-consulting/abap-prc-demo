"! <p class="shorttext synchronized">Deployment descriptor: Demo Material app</p>
"! BAdI ZAIK_FIORI_APP_DEPLOYMENT, filter SERVICE_BINDING = ZUI_PRC_DEMO_MATERIAL_O4: launchpad app and SU24
"! values of the service group.
"! Read by installation tools, not used at runtime.
CLASS zcl_prc_demo_depl_app_mat DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_aik_fiori_app_deployment.

ENDCLASS.



CLASS zcl_prc_demo_depl_app_mat IMPLEMENTATION.

  METHOD zif_aik_fiori_app_deployment~get_descriptor.
    " launchpad texts are data per language (not translated via text elements)
    result-launchpad_app = VALUE #(
      catalog = `ZABAP_PROCESSING_CENTER` semantic_object = `ABAP_PRC_Demo_Material` action = `show`
      ui5_app_id = `abap.demo.processingcenter.demomaterial` bsp = `ZPRCDEMOMAT`
      texts = VALUE #( ( langu = `E` title = `Demo: Material` subtitle = `Show and Manage` ) ##NO_TEXT
                       ( langu = `D` title = `Demo: Material` subtitle = `Anzeigen und verwalten` ) ) ) ##NO_TEXT.
    " SU24: start authorization (check only); the app checks no further authorization objects
    result-su24 = VALUE #(
      object = `G4BA` name = `ZUI_PRC_DEMO_MATERIAL_O4`
      authorizations = VALUE #( ( object = `S_START` okflag = `X` ) ) ).
  ENDMETHOD.

ENDCLASS.

