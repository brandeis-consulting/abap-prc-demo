"! <p class="shorttext synchronized">Deployment descriptor: Demo Service Contracts app</p>
"! BAdI ZAIK_FIORI_APP_DEPLOYMENT, filter SERVICE_BINDING = ZUI_PRC_DEMO_SRVCTR_O4: launchpad app and SU24
"! values of the service group.
"! Read by installation tools, not used at runtime.
CLASS zcl_prc_demo_depl_app_srvctr DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_aik_fiori_app_deployment.

ENDCLASS.



CLASS zcl_prc_demo_depl_app_srvctr IMPLEMENTATION.

  METHOD zif_aik_fiori_app_deployment~get_descriptor.
    " launchpad texts are data per language (not translated via text elements)
    result-launchpad_app = VALUE #(
      catalog = `ZABAP_PROCESSING_CENTER` semantic_object = `ABAP_PRC_Demo_ServiceContract` action = `show`
      ui5_app_id = `abap.demo.processingcenter.demosrvctr` bsp = `ZPRCDEMOSRVCTR`
      texts = VALUE #( ( langu = `E` title = `Demo: Service Contracts` subtitle = `Mass Rate Adjustment` ) ##NO_TEXT
                       ( langu = `D` title = `Demo: Serviceverträge` subtitle = `Massenanpassung der Preise` ) ) ) ##NO_TEXT.
    " SU24: start authorization (check only); the app checks no further authorization objects
    result-su24 = VALUE #(
      object = `G4BA` name = `ZUI_PRC_DEMO_SRVCTR_O4`
      authorizations = VALUE #( ( object = `S_START` okflag = `X` ) ) ).
  ENDMETHOD.

ENDCLASS.

