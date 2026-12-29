CLASS lcl_root DEFINITION INHERITING FROM zcl_prc_transition_handlr_base ABSTRACT.
  PROTECTED SECTION.
    METHODS get_message_prefix_for_log REDEFINITION.
ENDCLASS.


CLASS lcl_root IMPLEMENTATION.

  METHOD get_message_prefix_for_log.
    " Equipment &1: (own message class - the scenario does not depend on Create Equipment)
    MESSAGE i005(zprc_demo_event_equi) WITH i_processed_object_ext_id INTO DATA(message_prefix) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.

ENDCLASS.


"! Assigns the new equipment to the next free item: the first item without equipment
"! of a service contract in one of the statuses of the payload, by contract and item number.
"! Adds the contract and the item to the payload.
"! The update goes through the service contract BO, so its lock applies: if the contract
"! is locked, the step fails and the retry job assigns the equipment later.
"! Steps run in parallel: after the update has locked the contract, the item is
"! read again. If it is no longer free, the step fails instead of overwriting it.
CLASS lcl_assign_to_srv_ctr DEFINITION INHERITING FROM lcl_root.
  PROTECTED SECTION.
    METHODS get_success_message REDEFINITION.
    METHODS get_failure_message REDEFINITION.
    METHODS perform_transition REDEFINITION.

  PRIVATE SECTION.
    " For the messages, without leading zeros
    DATA mv_equipment_id TYPE string.
    DATA mv_contract_id  TYPE c LENGTH 10.
    DATA mv_item_number  TYPE c LENGTH 6.
ENDCLASS.


CLASS lcl_assign_to_srv_ctr IMPLEMENTATION.
  METHOD perform_transition.
    mv_equipment_id = |{ i_processed_object_ext_id ALPHA = OUT }|.

    " Remembered by the event handler when the equipment was created
    DATA(payload) = zcl_prc_demo_equi_assign_proc=>from_payload( c_payload_json ).
    DATA statuses TYPE RANGE OF zprc_demo_lifecycle_status.
    statuses = VALUE #( FOR status IN payload-criteria-contract_statuses
                        ( sign = 'I' option = 'EQ' low = status ) ).
    " An empty range would select every contract, also the released ones
    ASSERT statuses IS NOT INITIAL.

    SELECT FROM zr_prc_demo_servicecontractitm AS item
             INNER JOIN zr_prc_demo_servicecontract AS contract ON contract~UUID = item~ParentUUID
           FIELDS item~UUID, item~ItemNumber, contract~ServiceContractID
           WHERE item~EquipmentId         = @space
             AND contract~LifecycleStatus IN @statuses
           ORDER BY contract~ServiceContractID, item~ItemNumber
           INTO TABLE @DATA(lt_free_items)
           UP TO 1 ROWS.

    IF lt_free_items IS INITIAL.
      " No free item in an open or in-process service contract
      MESSAGE e003(zprc_demo_event_equi) INTO DATA(lv_dummy_message) ##NEEDED.
      get_message_handler( )->add_message_from_sy( ).
    ENDIF.

    DATA(ls_free_item) = lt_free_items[ 1 ].
    mv_contract_id = |{ ls_free_item-ServiceContractID ALPHA = OUT }|.
    mv_item_number = |{ ls_free_item-ItemNumber ALPHA = OUT }|.

    MODIFY ENTITIES OF zr_prc_demo_servicecontract
           ENTITY ServiceContractItem
           UPDATE FIELDS ( EquipmentId )
           WITH VALUE #( ( UUID = ls_free_item-UUID EquipmentId = i_processed_object_ext_id ) )
           FAILED DATA(ls_failed)
           REPORTED DATA(ls_reported).

    IF line_exists( ls_failed-servicecontractitem[ %fail-cause = if_abap_behv=>cause-locked ] ).
      " Service contract &1 is locked - the step fails, the retry job tries again later.
      " The readable message instead of the technical lock message of the BO.
      MESSAGE e004(zprc_demo_event_equi) WITH mv_contract_id INTO lv_dummy_message ##NEEDED.
      get_message_handler( )->add_message_from_sy( ).
    ENDIF.
    " FAILED or an error in REPORTED fails the step
    get_message_handler( )->add_eml_modify_result( i_failed   = ls_failed
                                                   i_reported = ls_reported ).

    " The item was selected without a lock. Only now, with the contract locked, nobody else can
    " change it: is it still free? Read from the database, where the update is not saved yet.
    SELECT SINGLE FROM zprc_demo_sc_itm AS item
             INNER JOIN zprc_demo_srvctr AS contract ON contract~uuid = item~parent_uuid
           FIELDS @abap_true
           WHERE item~uuid                 = @ls_free_item-UUID
             AND item~equipment_id         = @space
             AND contract~lifecycle_status IN @statuses
           INTO @DATA(lv_still_free) ##NEEDED.
    IF sy-subrc <> 0.
      " Service contract &1 has changed - the step fails, the retry job looks for another item
      MESSAGE e007(zprc_demo_event_equi) WITH mv_contract_id INTO lv_dummy_message ##NEEDED.
      get_message_handler( )->add_message_from_sy( ).
    ENDIF.

    " Shown in the app Processed Object. If the step fails, the payload stays as it was.
    payload-assigned_to = VALUE #( contract_id = ls_free_item-ServiceContractID
                                   item_number = ls_free_item-ItemNumber ).
    c_payload_json = zcl_prc_demo_equi_assign_proc=>to_payload( payload ).
  ENDMETHOD.

  METHOD get_failure_message.
    " Equipment &1 could not be assigned to a service contract
    MESSAGE e002(zprc_demo_event_equi) WITH mv_equipment_id INTO DATA(lv_dummy_message) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.

  METHOD get_success_message.
    " Equipment &1 assigned to service contract &2, item &3
    MESSAGE s001(zprc_demo_event_equi) WITH mv_equipment_id mv_contract_id mv_item_number
            INTO DATA(lv_dummy_message) ##NEEDED.
    r_message = sy_message( ).
  ENDMETHOD.
ENDCLASS.
