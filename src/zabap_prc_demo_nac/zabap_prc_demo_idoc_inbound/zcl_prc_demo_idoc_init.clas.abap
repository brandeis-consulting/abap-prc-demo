"! <p class="shorttext synchronized">ABAP-PRC Demo: Send IDocs with equipment (F9)</p>
"!
"! Classrun: plays the other system. It sends three IDocs through the normal IDoc
"! inbound processing of SAP, right and wrong data, and writes their status to the
"! console. The records of earlier runs are deleted before; their IDocs stay.
"! The IDoc settings have to exist, and the equipment and categories of
"! ZCL_PRC_DEMO_COMMON_INIT.
CLASS zcl_prc_demo_idoc_init DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

    "! Logical system that plays the sender
    CONSTANTS co_sender TYPE edidc-sndprn VALUE 'ZPRC_DEMO'.

  PROTECTED SECTION.
  PRIVATE SECTION.
    TYPES tt_segments TYPE STANDARD TABLE OF z1prc_demo_equipment WITH EMPTY KEY.
    TYPES tt_idocs    TYPE STANDARD TABLE OF tt_segments WITH EMPTY KEY.
    TYPES: BEGIN OF ty_result,
             idoc   TYPE edidc-docnum,
             status TYPE edidc-status,
             text   TYPE string,
           END OF ty_result.

    METHODS delete_records.
    METHODS get_idocs RETURNING VALUE(r_idocs) TYPE tt_idocs.
    METHODS send IMPORTING i_segments      TYPE tt_segments
                 RETURNING VALUE(r_result) TYPE ty_result.
    "! The latest status of the IDoc with its message
    METHODS get_result IMPORTING i_idoc          TYPE edidc-docnum
                       RETURNING VALUE(r_result) TYPE ty_result.
ENDCLASS.



CLASS zcl_prc_demo_idoc_init IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    delete_records( ).
    DATA(all_received) = abap_true.

    LOOP AT get_idocs( ) INTO DATA(segments).
      DATA(result) = send( segments ).
      out->write( |IDoc { result-idoc ALPHA = OUT }: status { result-status } { result-text }| ).
      IF result-status <> zcl_prc_demo_idoc_inbound=>co_status-stored.
        all_received = abap_false.
      ENDIF.
    ENDLOOP.

    IF all_received = abap_true.
      out->write( |Sender { co_sender }: see the app Demo: Inbound Equipment| ).
    ELSE.
      out->write( |Not received. Are the IDoc settings complete? See the documentation of package ZABAP_PRC_DEMO_IDOC_INBOUND| ).
    ENDIF.
  ENDMETHOD.


  METHOD delete_records.
    " Technical cleanup of the demo data of this sender: no authorization checks
    SELECT FROM zr_prc_demo_inboundequipment
      FIELDS InboundUUID
      WHERE Sender = @co_sender
      INTO TABLE @DATA(records).
    IF records IS INITIAL.
      RETURN.
    ENDIF.

    SELECT FROM zr_prc_processedobjecttp WITH PRIVILEGED ACCESS
      FIELDS UUID
      FOR ALL ENTRIES IN @records
      WHERE ExternalProcessedObjectUUID = @records-InboundUUID
        AND ProcessName                 = @zcl_prc_demo_create_equi_proc=>co_process_name
      INTO TABLE @DATA(processed).

    MODIFY ENTITIES OF zr_prc_processedobjecttp PRIVILEGED
           ENTITY ProcessedObject
           DELETE FROM VALUE #( FOR p IN processed ( %key-uuid = p-UUID ) ).
    MODIFY ENTITIES OF zr_prc_demo_inboundequipment
           ENTITY InboundEquipment
           DELETE FROM VALUE #( FOR r IN records ( %key-InboundUUID = r-InboundUUID ) ).
    COMMIT ENTITIES.
  ENDMETHOD.


  METHOD get_idocs.
    r_idocs = VALUE #(
        " Two right ones in one IDoc. Superordinate equipment without leading zeros, as other systems may send it
        ( VALUE #( ( equipment_number = 'IDOC000001' serial_number = 'SN-IDOC-1' equipment_category = 'EQC0000001' superordinate_equipment = '1' )
                   ( equipment_number = 'IDOC000002' serial_number = 'SN-IDOC-2' equipment_category = 'EQC0000002' ) ) )
        " Serial number missing
        ( VALUE #( ( equipment_number = 'IDOC000003' serial_number = ''          equipment_category = 'EQC0000001' ) ) )
        " Category unknown
        ( VALUE #( ( equipment_number = 'IDOC000004' serial_number = 'SN-IDOC-4' equipment_category = 'EQC0000099' ) ) ) ).
  ENDMETHOD.


  METHOD send.
    DATA segments TYPE STANDARD TABLE OF edidd WITH DEFAULT KEY.
    DATA idoc     TYPE edidc-docnum.

    " The receiver is this client
    SELECT SINGLE FROM t000
      FIELDS logsys
      WHERE mandt = @sy-mandt
      INTO @DATA(receiver).

    DATA(port)    = CONV edidc-sndpor( |SAP{ sy-sysid }| ).
    DATA(control) = VALUE edidc( direct = '2'
                                 mestyp = zcl_prc_demo_idoc_inbound=>co_message_type
                                 idoctp = zcl_prc_demo_idoc_inbound=>co_idoc_type
                                 sndpor = port
                                 sndprt = 'LS'
                                 sndprn = co_sender
                                 rcvpor = port
                                 rcvprt = 'LS'
                                 rcvprn = receiver ).
    segments = VALUE #( FOR segment IN i_segments
                        ( segnam = zcl_prc_demo_idoc_inbound=>co_segment
                          sdata  = segment ) ).

    " Stores the IDoc and starts its processing, with own commits
    CALL FUNCTION 'IDOC_WRITE_AND_START_INBOUND'
      EXPORTING
        i_edidc        = control
      IMPORTING
        docnum         = idoc
      TABLES
        i_edidd        = segments
      EXCEPTIONS
        idoc_not_saved = 1
        OTHERS         = 2.
    IF sy-subrc <> 0.
      r_result-text = 'could not be saved'.
      RETURN.
    ENDIF.
    COMMIT WORK AND WAIT.
    r_result = get_result( idoc ).
  ENDMETHOD.


  METHOD get_result.
    r_result-idoc = i_idoc.
    SELECT FROM edids
      FIELDS status, stamid, stamno, stapa1, stapa2, stapa3, stapa4
      WHERE docnum = @i_idoc
      ORDER BY countr DESCENDING
      INTO @DATA(latest)
      UP TO 1 ROWS.
    ENDSELECT.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    r_result-status = latest-status.
    IF latest-stamid IS NOT INITIAL.
      MESSAGE ID latest-stamid TYPE 'I' NUMBER latest-stamno
              WITH latest-stapa1 latest-stapa2 latest-stapa3 latest-stapa4
              INTO r_result-text.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
