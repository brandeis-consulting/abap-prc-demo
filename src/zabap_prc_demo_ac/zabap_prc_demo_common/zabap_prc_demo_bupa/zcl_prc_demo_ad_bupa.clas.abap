"! <p class="shorttext synchronized">App descriptor: Demo Business Partner app</p>
"! BAdI ZPRC_APP_DESCRIPTOR, filter OBJECT_NAME = ZUI_PRC_DEMO_BUPA_O4: launchpad app of the service
"! binding. Read by installation tools, not used at runtime.
CLASS zcl_prc_demo_ad_bupa DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_prc_app_descriptor.

ENDCLASS.



CLASS zcl_prc_demo_ad_bupa IMPLEMENTATION.

  METHOD zif_prc_app_descriptor~get_descriptor.
    " launchpad texts are data per language (not translated via text elements)
    result-app = VALUE #(
      catalog = `ZABAP_PROCESSING_CENTER` semantic_object = `ABAP_PRC_Demo_BusinessPartner` action = `show`
      ui5_app_id = `abap.demo.processingcenter.demobupa` bsp = `ZPRCDEMOBUPA`
      texts = VALUE #( ( langu = `E` title = `Demo: Business Partner` subtitle = `Show and Manage` ) ##NO_TEXT
                       ( langu = `D` title = `Demo: Geschäftspartner` subtitle = `Anzeigen und verwalten` ) ) ) ##NO_TEXT.
  ENDMETHOD.

ENDCLASS.
