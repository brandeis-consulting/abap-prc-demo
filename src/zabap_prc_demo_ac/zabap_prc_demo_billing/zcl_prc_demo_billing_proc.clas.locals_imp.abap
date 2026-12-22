"! START -> FINISHED: bills the items of the contract, then checks the total.
CLASS lcl_bill DEFINITION INHERITING FROM zcl_prc_transition_handlr_base.
  PROTECTED SECTION.
    METHODS perform_transition         REDEFINITION.
    METHODS get_success_message        REDEFINITION.
    METHODS get_message_prefix_for_log REDEFINITION.

  PRIVATE SECTION.
    TYPES ty_amount TYPE zprc_demo_billed-billed_amount.

    "! Total of the contract and its currency, set by PERFORM_TRANSITION
    DATA total    TYPE ty_amount.
    DATA currency TYPE zprc_demo_billed-currency.

    METHODS to_text IMPORTING i_amount      TYPE ty_amount
                    RETURNING VALUE(r_text) TYPE string.
ENDCLASS.


CLASS lcl_bill IMPLEMENTATION.

  METHOD perform_transition.
    DATA(limit) = CONV ty_amount( zcl_prc_demo_billing_proc=>from_payload( c_payload_json )-approval_limit ).

    SELECT FROM zprc_demo_sc_itm
      FIELDS item_number, quantity, net_price, discount_percent, currency
      WHERE parent_uuid = @i_processed_object_ext_uuid
      ORDER BY item_number
      INTO TABLE @DATA(items).
    IF items IS INITIAL.
      MESSAGE e001(zprc_demo_billing) WITH i_processed_object_ext_id INTO DATA(dummy) ##NEEDED.
      get_message_handler( )->add_message_from_sy( ).
    ENDIF.

    " Ordinary error: the action Check of the contract app clears the status, then resume
    SELECT SINGLE FROM zprc_demo_srvctr
      FIELDS error_status
      WHERE uuid = @i_processed_object_ext_uuid
      INTO @DATA(error_status).
    IF error_status = zcl_prc_demo_cons_check_proc=>error_status-contains_error.
      MESSAGE e007(zprc_demo_billing) WITH i_processed_object_ext_id INTO dummy.
      get_message_handler( )->add_message_from_sy( ).
    ENDIF.

    " The demo data has one currency per contract
    currency = items[ 1 ]-currency.
    GET TIME STAMP FIELD DATA(now).
    LOOP AT items INTO DATA(item).
      DATA(amount) = CONV ty_amount( item-quantity * item-net_price * ( 100 - item-discount_percent ) / 100 ).
      INSERT zprc_demo_billed FROM @( VALUE #( contract_uuid = i_processed_object_ext_uuid
                                                item_number   = item-item_number
                                                billed_amount = amount
                                                currency      = item-currency
                                                billed_at     = now ) ).
      IF sy-subrc <> 0.
        " The contract is billed already, e.g. by a parallel run
        MESSAGE e002(zprc_demo_billing) WITH i_processed_object_ext_id item-item_number INTO dummy.
        get_message_handler( )->add_message_from_sy( ).
      ENDIF.
      total += amount.

      DATA(amount_text) = to_text( amount ).
      " Not a success yet: above the limit the item is rolled back
      MESSAGE i003(zprc_demo_billing) WITH item-item_number amount_text currency INTO dummy.
      get_message_handler( )->add_message_from_sy( ).
    ENDLOOP.

    " Late precondition: only now is the total known. A resume would meet the same limit,
    " so the error does not fail the step: the object ends with it in FINISHED, and the
    " engine rolls back the items billed above.
    IF total > limit.
      DATA(total_text) = to_text( total ).
      DATA(limit_text) = to_text( limit ).
      MESSAGE e004(zprc_demo_billing) WITH i_processed_object_ext_id total_text limit_text currency INTO dummy.
      get_message_handler( )->add_message_from_sy( i_fail_step = abap_false ).
    ENDIF.
  ENDMETHOD.


  METHOD get_success_message.
    DATA(total_text) = to_text( total ).
    MESSAGE s005(zprc_demo_billing) WITH i_processed_object_ext_id total_text currency INTO DATA(dummy) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.


  METHOD get_message_prefix_for_log.
    MESSAGE i006(zprc_demo_billing) WITH i_processed_object_ext_id INTO DATA(dummy) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.


  METHOD to_text.
    r_text = |{ i_amount CURRENCY = currency NUMBER = USER }|.
  ENDMETHOD.

ENDCLASS.
