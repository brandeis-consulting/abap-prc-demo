"! <p class="shorttext synchronized">App descriptor of the ABAP-PRC demo apps</p>
"! Launchpad apps of the demos in the technical catalog of the core (see ZIF_PRC_APP_DESCRIPTOR);
"! created only when the demo BSPs are installed. Read by installation tools, not used at runtime.
CLASS zcl_prc_demo_app_descriptor DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_prc_app_descriptor.

ENDCLASS.



CLASS zcl_prc_demo_app_descriptor IMPLEMENTATION.

  METHOD zif_prc_app_descriptor~get_content.
    CONSTANTS lc_catalog TYPE string VALUE `ZABAP_PROCESSING_CENTER`.

    result-apps = VALUE #(
      ( catalog = lc_catalog semantic_object = `ABAP_PRC_Demo_ServiceContract` action = `show`
        ui5_app_id = `abap.demo.processingcenter.demosrvctr` bsp = `ZPRCDEMOSRVCTR`
        texts = VALUE #( ( langu = `E` title = `Demo: Service Contracts` subtitle = `Mass Rate Adjustment` )
                         ( langu = `D` title = `Demo: Serviceverträge` subtitle = `Massenanpassung der Preise` ) ) )
      ( catalog = lc_catalog semantic_object = `ABAP_PRC_Demo_Equipment` action = `show`
        ui5_app_id = `abap.demo.processingcenter.demoequi` bsp = `ZPRCDEMOEQUI`
        texts = VALUE #( ( langu = `E` title = `Demo: Equipment` subtitle = `Show and Manage` )
                         ( langu = `D` title = `Demo: Equipment` subtitle = `Anzeigen und verwalten` ) ) )
      ( catalog = lc_catalog semantic_object = `ABAP_PRC_Demo_Material` action = `show`
        ui5_app_id = `abap.demo.processingcenter.demomaterial` bsp = `ZPRCDEMOMAT`
        texts = VALUE #( ( langu = `E` title = `Demo: Material` subtitle = `Show and Manage` )
                         ( langu = `D` title = `Demo: Material` subtitle = `Anzeigen und verwalten` ) ) )
      ( catalog = lc_catalog semantic_object = `ABAP_PRC_Demo_BusinessPartner` action = `show`
        ui5_app_id = `abap.demo.processingcenter.demobupa` bsp = `ZPRCDEMOBUPA`
        texts = VALUE #( ( langu = `E` title = `Demo: Business Partner` subtitle = `Show and Manage` )
                         ( langu = `D` title = `Demo: Geschäftspartner` subtitle = `Anzeigen und verwalten` ) ) ) ).
  ENDMETHOD.

ENDCLASS.
