"! <p class="shorttext synchronized">ABAP-PRC Demo: Send equipment by RFC (F9)</p>
"!
"! Classrun: plays the other system. It calls Z_PRC_DEMO_RFC_RECEIVE_EQUI through an
"! RFC destination, right and wrong data in one message, and sends the message a
"! second time: it is confirmed again, but not stored twice. The records of earlier
"! runs are deleted before. The equipment and categories come from
"! ZCL_PRC_DEMO_COMMON_INIT.
CLASS zcl_prc_demo_rfc_init DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

    "! Name of the sending system
    CONSTANTS co_sender TYPE zprc_demo_eqin-sender VALUE 'WORKSHOP_RFC'.

  PROTECTED SECTION.
  PRIVATE SECTION.
    "! Destination of every system that leads back to itself, by a real RFC
    CONSTANTS co_destination    TYPE rfcdest VALUE 'NONE'.
    CONSTANTS co_message_number TYPE zprc_demo_eqin-message_number VALUE 'RFC-1'.

    METHODS get_equipment RETURNING VALUE(r_equipment) TYPE zprc_demo_t_inboundequi.
    METHODS send RETURNING VALUE(r_answer) TYPE string.
ENDCLASS.



CLASS zcl_prc_demo_rfc_init IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    zcl_prc_demo_create_equi_init=>delete_records( co_sender ).

    out->write( |Message { co_message_number }: { send( ) }| ).
    out->write( |Sent again: { send( ) }| ).
    out->write( |Sender { co_sender }: see the app Demo: Inbound Equipment| ).
  ENDMETHOD.


  METHOD get_equipment.
    r_equipment = VALUE #(
        " Superordinate equipment without leading zeros, as other systems may send it
        ( equipment_number = 'RFC0000001' serial_number = 'SN-RFC-1' equipment_category = 'EQC0000001' superordinate_equipment = '1' )
        ( equipment_number = 'RFC0000002' serial_number = 'SN-RFC-2' equipment_category = 'EQC0000002' )
        " Serial number missing
        ( equipment_number = 'RFC0000003' serial_number = ''         equipment_category = 'EQC0000001' )
        " Category unknown
        ( equipment_number = 'RFC0000004' serial_number = 'SN-RFC-4' equipment_category = 'EQC0000099' ) ).
  ENDMETHOD.


  METHOD send.
    DATA return  TYPE bapiret2.
    DATA failure TYPE c LENGTH 255.

    DATA(equipment) = get_equipment( ).
    CALL FUNCTION 'Z_PRC_DEMO_RFC_RECEIVE_EQUI' DESTINATION co_destination
      EXPORTING
        i_sender              = co_sender
        i_message_number      = co_message_number
        i_equipment           = equipment
      IMPORTING
        e_return              = return
      EXCEPTIONS
        system_failure        = 1 MESSAGE failure
        communication_failure = 2 MESSAGE failure
        OTHERS                = 3.
    r_answer = COND #( WHEN sy-subrc = 0 THEN |{ return-type } { return-message }|
                       ELSE |no answer. { failure }| ).
  ENDMETHOD.

ENDCLASS.
