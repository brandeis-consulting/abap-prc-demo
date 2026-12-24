"! <p class="shorttext synchronized">ABAP-PRC Demo: Initialize the data of all demos (F9)</p>
"!
"! Classrun: runs the init classes of the demos one after another. Each of them
"! deletes and recreates its data, writes its result to the console and can also
"! be run alone. If one ends with an exception, the others still run, and it is
"! named at the end.
CLASS zcl_prc_demo_all_init DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_part,
             name TYPE string,
             init TYPE REF TO if_oo_adt_classrun,
           END OF ty_part,
           tt_parts TYPE STANDARD TABLE OF ty_part WITH EMPTY KEY.

    METHODS get_parts RETURNING VALUE(r_parts) TYPE tt_parts.
ENDCLASS.



CLASS zcl_prc_demo_all_init IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    DATA failed TYPE string_table.

    LOOP AT get_parts( ) INTO DATA(part).
      TRY.
          part-init->main( out ).
        CATCH cx_root INTO DATA(error).
          " The deletions of this part must not be committed by the next one
          ROLLBACK ENTITIES.
          out->write( |{ part-name }: { error->get_text( ) }| ).
          APPEND part-name TO failed.
      ENDTRY.
    ENDLOOP.

    IF failed IS INITIAL.
      out->write( 'All demos initialized' ).
    ELSE.
      out->write( |Failed: { concat_lines_of( table = failed sep = `, ` ) }| ).
    ENDIF.
  ENDMETHOD.


  METHOD get_parts.
    " The master data comes first: several demos use it
    r_parts = VALUE #( ( name = `ZCL_PRC_DEMO_COMMON_INIT`      init = NEW zcl_prc_demo_common_init( ) )
                       ( name = `ZCL_PRC_DEMO_CREATE_EQUI_INIT` init = NEW zcl_prc_demo_create_equi_init( ) )
                       ( name = `ZCL_PRC_DEMO_BR_INIT`          init = NEW zcl_prc_demo_br_init( ) )
                       ( name = `ZCL_PRC_DEMO_BJ_INIT`          init = NEW zcl_prc_demo_bj_init( ) ) ).
  ENDMETHOD.

ENDCLASS.
