"! <p class="shorttext synchronized">ABAP-PRC Demo: Equipment from IDocs</p>
"!
"! The work of the function module Z_PRC_DEMO_IDOC_INPUT_EQUI. It only stores the
"! data: the checks run in the ABAP-PRC process afterwards. So the status of the
"! IDoc says whether it was received, and wrong data is corrected in the app
"! Demo: Inbound Equipment - not in the IDoc.
"!
"! No COMMIT WORK: the IDoc processing of SAP commits the status, the records and
"! their processed objects together.
CLASS zcl_prc_demo_idoc_inbound DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES tt_control TYPE STANDARD TABLE OF edidc WITH DEFAULT KEY.
    TYPES tt_data    TYPE STANDARD TABLE OF edidd WITH DEFAULT KEY.
    TYPES tt_status  TYPE STANDARD TABLE OF bdidocstat WITH DEFAULT KEY.
    TYPES tt_return  TYPE STANDARD TABLE OF bdwfretvar WITH DEFAULT KEY.

    CONSTANTS co_message_type TYPE edidc-mestyp VALUE 'ZPRC_DEMO_EQUIPMENT'.
    CONSTANTS co_idoc_type    TYPE edidc-idoctp VALUE 'ZPRC_DEMO_EQUIPMENT01'.
    CONSTANTS co_segment      TYPE edidd-segnam VALUE 'Z1PRC_DEMO_EQUIPMENT'.

    CONSTANTS: BEGIN OF co_status,
                 stored     TYPE bdidocstat-status VALUE '53',
                 not_stored TYPE bdidocstat-status VALUE '51',
               END OF co_status.

    "! Stores the equipment of the IDocs
    "!
    "! @parameter i_control | IDocs of the package
    "! @parameter i_data    | Their segments
    "! @parameter e_result  | Initial: all IDocs are stored
    "! @parameter e_status  | New status of every IDoc
    "! @parameter e_return  | Every IDoc as processed or as wrong
    CLASS-METHODS process IMPORTING i_control TYPE tt_control
                                    i_data    TYPE tt_data
                          EXPORTING e_result  TYPE bdwf_param-result
                                    e_status  TYPE tt_status
                                    e_return  TYPE tt_return.

  PROTECTED SECTION.
  PRIVATE SECTION.
    "! Values that the IDoc processing of SAP expects from an inbound function module
    CONSTANTS: BEGIN OF co_workflow,
                 error           TYPE bdwf_param-result    VALUE '99999',
                 processed_idocs TYPE bdwfretvar-wf_param VALUE 'Processed_IDOCs',
                 error_idocs     TYPE bdwfretvar-wf_param VALUE 'Error_IDOCs',
               END OF co_workflow.

    CLASS-METHODS get_equipment IMPORTING i_idoc_number      TYPE edidc-docnum
                                          i_data             TYPE tt_data
                                RETURNING VALUE(r_equipment) TYPE zcl_prc_demo_inboundequi=>tt_equipment.

    "! Stores one IDoc. The result is the message for its status
    CLASS-METHODS store_idoc IMPORTING i_control        TYPE edidc
                                       i_equipment      TYPE zcl_prc_demo_inboundequi=>tt_equipment
                             RETURNING VALUE(r_message) TYPE symsg.
ENDCLASS.



CLASS zcl_prc_demo_idoc_inbound IMPLEMENTATION.

  METHOD process.
    CLEAR: e_result, e_status, e_return.

    LOOP AT i_control INTO DATA(control).
      DATA(message) = store_idoc( i_control   = control
                                  i_equipment = get_equipment( i_idoc_number = control-docnum
                                                               i_data        = i_data ) ).
      DATA(stored) = xsdbool( message-msgty = 'S' ).

      APPEND VALUE #( docnum = control-docnum
                      status = COND #( WHEN stored = abap_true THEN co_status-stored ELSE co_status-not_stored )
                      msgty  = message-msgty
                      msgid  = message-msgid
                      msgno  = message-msgno
                      msgv1  = message-msgv1
                      uname  = sy-uname
                      repid  = sy-repid ) TO e_status.
      APPEND VALUE #( wf_param   = COND #( WHEN stored = abap_true THEN co_workflow-processed_idocs
                                                                    ELSE co_workflow-error_idocs )
                      doc_number = control-docnum ) TO e_return.
      IF stored = abap_false.
        e_result = co_workflow-error.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_equipment.
    DATA segment TYPE z1prc_demo_equipment.

    LOOP AT i_data INTO DATA(data) WHERE docnum = i_idoc_number
                                     AND segnam = co_segment.
      segment = data-sdata.
      APPEND CORRESPONDING #( segment ) TO r_equipment.
    ENDLOOP.
  ENDMETHOD.


  METHOD store_idoc.
    IF i_equipment IS INITIAL.
      MESSAGE e024(zprc_demo_api_equi) INTO DATA(text) ##NEEDED.
    ELSEIF zcl_prc_demo_inboundequi=>store( i_sender         = CONV #( i_control-sndprn )
                                            i_message_number = CONV #( i_control-docnum )
                                            i_equipment      = i_equipment ) = abap_true.
      MESSAGE s023(zprc_demo_api_equi) WITH |{ lines( i_equipment ) }| INTO text.
    ELSE.
      MESSAGE e025(zprc_demo_api_equi) INTO text.
    ENDIF.
    r_message = CORRESPONDING #( sy ).
  ENDMETHOD.

ENDCLASS.
