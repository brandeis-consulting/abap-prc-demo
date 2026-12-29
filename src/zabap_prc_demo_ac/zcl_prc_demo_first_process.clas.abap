"! <p class="shorttext synchronized">ABAP-PRC Demo: The smallest process (F9)</p>
"!
"! One class is the process, its only step and the start. Run it with F9 in ADT, then
"! find object 4711 in the app Processed Object. Every run creates a new object.
"! The other demos show a class of its own for each step, messages, errors and payload.
CLASS zcl_prc_demo_first_process DEFINITION PUBLIC
  INHERITING FROM zcl_prc_transition_handlr_base FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_prc_process.
    INTERFACES if_oo_adt_classrun.

    CONSTANTS co_class_name   TYPE zprc_process_impl_class VALUE 'ZCL_PRC_DEMO_FIRST_PROCESS'.
    CONSTANTS co_process_name TYPE zprc_process_name       VALUE 'DEMO_FIRST_PROCESS'.

  PROTECTED SECTION.
    METHODS perform_transition REDEFINITION.
ENDCLASS.



CLASS zcl_prc_demo_first_process IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    " Creates the object, commits and processes it
    zcl_prc_processing_api=>get_instance( )->create_and_process(
        VALUE #( ( processName      = co_process_name
                   factoryClassName = co_class_name
                   processedObject  = '4711' ) ) ).
    out->write( 'Object 4711 processed - see the app Processed Object' ).
  ENDMETHOD.


  METHOD zif_prc_process~get_process_name.
    r_process_name = co_process_name.
  ENDMETHOD.


  METHOD zif_prc_process~get_process_name_text.
    " First Process
    MESSAGE s001(zprc_demo_first) INTO r_text.
  ENDMETHOD.


  METHOD zif_prc_process~get_transitions.
    r_transitions = VALUE #( ( start_state = zif_prc_process=>co_start
                               end_state   = zif_prc_process=>co_finished ) ).
  ENDMETHOD.


  METHOD zif_prc_process~get_transition_handler.
    r_transition_handler = NEW zcl_prc_demo_first_process( ).
  ENDMETHOD.


  METHOD zif_prc_process~get_url_for_processed_object.
    " No app for this object: no link
  ENDMETHOD.


  METHOD perform_transition.
    " Your logic goes here: EML or a released BAPI wrapper, no COMMIT WORK
  ENDMETHOD.

ENDCLASS.
