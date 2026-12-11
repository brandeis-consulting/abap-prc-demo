CLASS zcl_prc_demo_create_equi_init DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

    CLASS-METHODS initialize.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_prc_demo_create_equi_init IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    initialize( ).
    COMMIT ENTITIES.
    out->write( |Demo process instances created { cl_abap_context_info=>get_system_time( ) }| ).
  ENDMETHOD.

  METHOD initialize.
    " Technical cleanup of the demo data: no authorization checks
    SELECT Uuid FROM ZR_PRC_ProcessedObjectTP WITH PRIVILEGED ACCESS
      WHERE ProcessName = @zcl_prc_demo_create_equi_proc=>co_process_name
      INTO TABLE @DATA(lt_existing).

    MODIFY ENTITIES OF ZR_PRC_ProcessedObjectTP PRIVILEGED
           ENTITY ProcessedObject
           DELETE FROM VALUE #( FOR k IN lt_existing
                                ( %key-uuid = k-uuid ) ).

    " Commits (together with the deletion above) and processes the new objects
    zcl_prc_processing_api=>get_instance( )->create_and_process(
        VALUE #( FOR i = 1 UNTIL i > 20
                 ( processName      = zcl_prc_demo_create_equi_proc=>co_process_name
                   FactoryClassName = zcl_prc_demo_create_equi_proc=>co_class_name
                   processedObject  = |EQUI{ i ALIGN = RIGHT PAD = '0' WIDTH = 3 }| ) ) ).
    " No mailAddress: the demo sends no error notification (pass your own address to try it)
  ENDMETHOD.


ENDCLASS.
