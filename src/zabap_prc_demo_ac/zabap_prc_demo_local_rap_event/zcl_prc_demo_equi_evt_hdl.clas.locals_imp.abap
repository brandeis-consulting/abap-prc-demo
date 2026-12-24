CLASS lhe_equipment DEFINITION INHERITING FROM cl_abap_behavior_event_handler.
  PRIVATE SECTION.
    METHODS on_equipment_created FOR ENTITY EVENT
      equipment_created FOR Equipment~equipment_created.

ENDCLASS.

CLASS lhe_equipment IMPLEMENTATION.
  METHOD on_equipment_created.
    cl_abap_tx=>save( ).

    " The equipment itself is not copied: the step gets its key
    DATA(payload_json) = zcl_prc_demo_equi_assign_proc=>to_payload(
                             zcl_prc_demo_equi_assign_proc=>get_initial_payload( ) ).

    TRY.
        zcl_prc_processing_api=>get_instance( )->create_and_schedule_bgpf(
          VALUE #( FOR k IN equipment_created
                   ( processedObject  = k-Identifier
                     processName      = zcl_prc_demo_equi_assign_proc=>co_process_name
                     factoryClassName = zcl_prc_demo_equi_assign_proc=>co_class_name
                     payloadJson      = payload_json ) ) ).
                     " No mailAddress: the demo sends no error notification. To try the job
                     " ZAJT_PRC_ERROR_NOTIFICATION, pass your own address as mailAddress.
      CATCH cx_bgmc ##NO_HANDLER.
        " Decision of this consumer: the equipment is saved already, so the objects are kept.
        " They stay in their start state and the retry job assigns the equipment later.
        " A consumer that must not continue without immediate processing rolls back instead.
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
