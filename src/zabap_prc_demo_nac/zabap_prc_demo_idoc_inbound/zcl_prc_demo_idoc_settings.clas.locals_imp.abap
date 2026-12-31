CLASS lcl_access DEFINITION FINAL.

  PUBLIC SECTION.
    INTERFACES lif_access.

  PRIVATE SECTION.
    CONSTANTS co_message_type TYPE edidc-mestyp VALUE zcl_prc_demo_idoc_inbound=>co_message_type.
    CONSTANTS co_idoc_type    TYPE edidc-idoctp VALUE zcl_prc_demo_idoc_inbound=>co_idoc_type.
    CONSTANTS co_sender       TYPE edidc-sndprn VALUE zcl_prc_demo_idoc_init=>co_sender.
    CONSTANTS co_partner_type TYPE edidc-sndprt VALUE 'LS'.
    CONSTANTS co_text         TYPE c LENGTH 40 VALUE 'ABAP-PRC Demo: Equipment'.
    CONSTANTS co_sender_text  TYPE c LENGTH 40 VALUE 'ABAP-PRC Demo: Sender'.

    "! Starts the report for one setting. The views of one function group share
    "! their global data, so each setting gets a new session
    METHODS maintain_in_own_session IMPORTING i_id           TYPE i
                                              i_action       TYPE vimty_tcode
                                              i_request      TYPE e070-trkorr
                                    RETURNING VALUE(r_error) TYPE string.
    "! One row through the generated maintenance of the view, without its screen
    METHODS maintain IMPORTING i_id           TYPE i
                               i_action       TYPE vimty_tcode
                               i_request      TYPE e070-trkorr
                     RETURNING VALUE(r_error) TYPE string.
    "! A process code and its function module (TBD52) need each other: TBD52 accepts only
    "! an existing process code, and for a new one with function module SAP starts the
    "! maintenance of TBD52 itself (report RSETBD52), which fails in a job. So the process
    "! code starts with another processing type and gets the right one at the end
    METHODS create_process_code IMPORTING i_request      TYPE e070-trkorr
                                RETURNING VALUE(r_error) TYPE string.
    METHODS call_maintenance IMPORTING i_view         TYPE dd02v-tabname
                                       i_action       TYPE vimty_tcode
                                       i_request      TYPE e070-trkorr
                                       i_entry        TYPE any
                             RETURNING VALUE(r_error) TYPE string.
    METHODS create_partner RETURNING VALUE(r_error) TYPE string.
    METHODS create_partner_inbound RETURNING VALUE(r_error) TYPE string.
    METHODS delete_partner RETURNING VALUE(r_error) TYPE string.
    METHODS delete_partner_inbound RETURNING VALUE(r_error) TYPE string.
    "! Commit, or roll back and return the message
    METHODS finish IMPORTING i_subrc        TYPE sy-subrc
                   RETURNING VALUE(r_error) TYPE string.
ENDCLASS.


CLASS lcl_access IMPLEMENTATION.

  METHOD lif_access~get_client.
    SELECT SINGLE FROM t000
      FIELDS cccategory, cccoractiv, ccnocliind
      WHERE mandt = @sy-mandt
      INTO @r_client.
  ENDMETHOD.


  METHOD lif_access~is_request_open.
    SELECT SINGLE FROM e070
      FIELDS @abap_true
      WHERE trkorr     = @i_request
        AND trfunction = @i_type
        AND trstatus IN ( 'D', 'L' )
      INTO @r_open.
  ENDMETHOD.


  METHOD lif_access~get_missing_authority.
    DATA activities TYPE STANDARD TABLE OF activ_auth WITH EMPTY KEY.

    IF i_view IS INITIAL.
      " EDI_AGREE_* check it only for calls from outside
      activities = VALUE #( ( '01' ) ( '02' ) ).
      LOOP AT activities INTO DATA(activity).
        AUTHORITY-CHECK OBJECT 'S_IDOCPART'
                        ID 'EDI_TCD' FIELD 'WE20'
                        ID 'ACTVT'   FIELD activity
                        ID 'EDI_PRN' FIELD co_sender
                        ID 'EDI_PRT' FIELD co_partner_type.
        IF sy-subrc <> 0.
          r_missing = |S_IDOCPART: ACTVT 01 + 02, EDI_PRN { co_sender }, EDI_PRT { co_partner_type }, EDI_TCD WE20|.
          RETURN.
        ENDIF.
      ENDLOOP.
      RETURN.
    ENDIF.

    CALL FUNCTION 'VIEW_AUTHORITY_CHECK'
      EXPORTING
        view_action                    = 'U'
        view_name                      = i_view
        no_warning_for_clientindep     = abap_true
      EXCEPTIONS
        invalid_action                 = 1
        no_authority                   = 2
        no_clientindependent_authority = 3
        table_not_found                = 4
        no_linedependent_authority     = 5
        OTHERS                         = 6.
    r_missing = SWITCH #( sy-subrc
                          WHEN 0 THEN ``
                          WHEN 3 THEN `S_TABU_CLI: CLIIDMAINT X`
                          ELSE |S_TABU_NAM: ACTVT 02, TABLE { i_view }| ).
  ENDMETHOD.


  METHOD lif_access~get_state.
    CASE i_id.
      WHEN zcl_prc_demo_idoc_settings=>co_id-message_type.
        SELECT SINGLE FROM edmsg
          FIELDS @abap_true
          WHERE msgtyp = @co_message_type
          INTO @r_state-found.
      WHEN zcl_prc_demo_idoc_settings=>co_id-idoc_type.
        SELECT SINGLE FROM edimsg
          FIELDS @abap_true
          WHERE mestyp  = @co_message_type
            AND idoctyp = @co_idoc_type
            AND cimtyp  = @space
          INTO @r_state-found.
      WHEN zcl_prc_demo_idoc_settings=>co_id-function_module.
        SELECT SINGLE FROM edifct
          FIELDS @abap_true, direct
          WHERE fctnam  = @zcl_prc_demo_idoc_settings=>co_function
            AND fctvrs  = 'F'
            AND idoctyp = @co_idoc_type
            AND cimtyp  = @space
            AND mestyp  = @co_message_type
            AND mescod  = @space
            AND mesfct  = @space
            AND objnam  = @space
          INTO @r_state.
      WHEN zcl_prc_demo_idoc_settings=>co_id-input_type.
        SELECT SINGLE FROM tbd51
          FIELDS @abap_true, input_type
          WHERE funcname = @zcl_prc_demo_idoc_settings=>co_function
          INTO @r_state.
      WHEN zcl_prc_demo_idoc_settings=>co_id-process_code.
        SELECT SINGLE FROM tede2
          FIELDS @abap_true, edivr2
          WHERE evcode = @zcl_prc_demo_idoc_settings=>co_process_code
          INTO @r_state.
      WHEN zcl_prc_demo_idoc_settings=>co_id-process_module.
        SELECT SINGLE FROM tbd52
          FIELDS funcname, event_type, mass_event, packetobjt, idocobjtyp, event_end
          WHERE evcode = @zcl_prc_demo_idoc_settings=>co_process_code
          INTO @DATA(process_module).
        IF sy-subrc = 0.
          r_state = VALUE #( found  = abap_true
                             values = |{ process_module-funcname } / { process_module-event_type } / { process_module-mass_event } / |
                                   && |{ process_module-packetobjt } / { process_module-idocobjtyp } / { process_module-event_end }| ).
        ENDIF.
      WHEN zcl_prc_demo_idoc_settings=>co_id-logical_system.
        SELECT SINGLE FROM tbdls
          FIELDS @abap_true
          WHERE logsys = @co_sender
          INTO @r_state-found.
      WHEN zcl_prc_demo_idoc_settings=>co_id-partner.
        SELECT SINGLE FROM edpp1
          FIELDS @abap_true, matlvl
          WHERE parnum = @co_sender
            AND partyp = @co_partner_type
          INTO @r_state.
      WHEN zcl_prc_demo_idoc_settings=>co_id-partner_inbound.
        SELECT SINGLE FROM edp21
          FIELDS evcode, synchk, inmod
          WHERE sndprn = @co_sender
            AND sndprt = @co_partner_type
            AND sndpfc = @space
            AND mestyp = @co_message_type
            AND mescod = @space
            AND mesfct = @space
            AND test   = @space
          INTO @DATA(inbound).
        IF sy-subrc = 0.
          r_state = VALUE #( found  = abap_true
                             values = |{ inbound-evcode } / { inbound-synchk } / { inbound-inmod }| ).
        ENDIF.
    ENDCASE.
  ENDMETHOD.


  METHOD lif_access~is_in_use.
    CASE i_id.
      WHEN zcl_prc_demo_idoc_settings=>co_id-partner_inbound.
        RETURN.

      WHEN zcl_prc_demo_idoc_settings=>co_id-partner.
        SELECT FROM edp21
          FIELDS mestyp, sndpfc, mescod, mesfct, test
          WHERE sndprn = @co_sender
            AND sndprt = @co_partner_type
          INTO TABLE @DATA(inbound).
        IF i_ignore_demo = abap_true.
          DELETE inbound WHERE mestyp = co_message_type AND sndpfc IS INITIAL AND mescod IS INITIAL
                           AND mesfct IS INITIAL AND test IS INITIAL.
        ENDIF.
        SELECT SINGLE FROM edp13
          FIELDS @abap_true
          WHERE rcvprn = @co_sender
            AND rcvprt = @co_partner_type
          INTO @r_in_use.
        IF inbound IS NOT INITIAL.
          r_in_use = abap_true.
        ENDIF.

      WHEN zcl_prc_demo_idoc_settings=>co_id-logical_system.
        " Every client, because the logical system belongs to all of them
        SELECT FROM edpp1 USING ALL CLIENTS
          FIELDS mandt
          WHERE parnum = @co_sender
            AND partyp = @co_partner_type
          INTO TABLE @DATA(clients).
        IF i_ignore_demo = abap_true.
          DELETE clients WHERE mandt = sy-mandt.
        ENDIF.
        SELECT SINGLE FROM t000
          FIELDS @abap_true
          WHERE logsys = @co_sender
          INTO @r_in_use.
        IF clients IS NOT INITIAL.
          r_in_use = abap_true.
        ENDIF.

      WHEN OTHERS.
        " Message type and process code in the profile of any partner. The process
        " code belongs to this client, the other settings to all clients
        DATA(this_client_only) = xsdbool(    i_id = zcl_prc_demo_idoc_settings=>co_id-process_code
                                          OR i_id = zcl_prc_demo_idoc_settings=>co_id-process_module ).
        SELECT FROM edp21 USING ALL CLIENTS
          FIELDS mandt, sndprn, sndprt
          WHERE mestyp = @co_message_type
             OR evcode = @zcl_prc_demo_idoc_settings=>co_process_code
          INTO TABLE @DATA(partners).
        IF i_ignore_demo = abap_true.
          DELETE partners WHERE mandt = sy-mandt AND sndprn = co_sender AND sndprt = co_partner_type.
        ENDIF.
        IF this_client_only = abap_true.
          DELETE partners WHERE mandt <> sy-mandt.
          r_in_use = xsdbool( partners IS NOT INITIAL ).
          RETURN.
        ENDIF.
        SELECT SINGLE FROM edp13 USING ALL CLIENTS
          FIELDS @abap_true
          WHERE mestyp = @co_message_type
          INTO @r_in_use.
        IF partners IS NOT INITIAL.
          r_in_use = abap_true.
        ENDIF.
    ENDCASE.
  ENDMETHOD.


  METHOD lif_access~create.
    r_error = SWITCH #( i_id
                        WHEN zcl_prc_demo_idoc_settings=>co_id-partner         THEN create_partner( )
                        WHEN zcl_prc_demo_idoc_settings=>co_id-partner_inbound THEN create_partner_inbound( )
                        ELSE COND #( WHEN i_own_session = abap_true
                                     THEN maintain_in_own_session( i_id = i_id i_action = 'INS' i_request = i_request )
                                     ELSE maintain( i_id = i_id i_action = 'INS' i_request = i_request ) ) ).
  ENDMETHOD.


  METHOD lif_access~delete.
    r_error = SWITCH #( i_id
                        WHEN zcl_prc_demo_idoc_settings=>co_id-partner         THEN delete_partner( )
                        WHEN zcl_prc_demo_idoc_settings=>co_id-partner_inbound THEN delete_partner_inbound( )
                        ELSE COND #( WHEN i_own_session = abap_true
                                     THEN maintain_in_own_session( i_id = i_id i_action = 'DEL' i_request = i_request )
                                     ELSE maintain( i_id = i_id i_action = 'DEL' i_request = i_request ) ) ).
  ENDMETHOD.


  METHOD maintain_in_own_session.
    DATA(create) = xsdbool( i_action = 'INS' ).
    DATA(remove) = xsdbool( i_action = 'DEL' ).
    DATA workbench TYPE e070-trkorr.
    DATA customizing TYPE e070-trkorr.

    IF    i_id = zcl_prc_demo_idoc_settings=>co_id-process_code
       OR i_id = zcl_prc_demo_idoc_settings=>co_id-process_module.
      customizing = i_request.
    ELSE.
      workbench = i_request.
    ENDIF.

    FREE MEMORY ID zcl_prc_demo_idoc_settings=>co_memory_id.
    SUBMIT zprc_demo_idoc_settings
      WITH p_create = create
      WITH p_remove = remove
      WITH p_logsys = remove
      WITH p_trkorr = workbench
      WITH p_trcust = customizing
      WITH p_go     = abap_true
      WITH p_only   = i_id
      EXPORTING LIST TO MEMORY
      AND RETURN.
    IMPORT message = r_error FROM MEMORY ID zcl_prc_demo_idoc_settings=>co_memory_id.
    IF sy-subrc <> 0.
      CLEAR r_error.
    ENDIF.
    FREE MEMORY ID zcl_prc_demo_idoc_settings=>co_memory_id.
  ENDMETHOD.


  METHOD create_process_code.
    " Type 5 needs an existing process of the old workflow. It is never started: no
    " partner uses the process code yet
    SELECT MIN( prctp ) FROM twfpt INTO @DATA(process).

    DATA(process_code) = VALUE ved2_tede2( mandt  = sy-mandt
                                           evcode = zcl_prc_demo_idoc_settings=>co_process_code
                                           edivr2 = '5'
                                           evenid = process
                                           descrp = co_text ).
    r_error = call_maintenance( i_view    = 'VED2_TEDE2'
                                i_action  = 'INS'
                                i_request = i_request
                                i_entry   = process_code ).
    IF r_error IS NOT INITIAL.
      RETURN.
    ENDIF.

    IF lif_access~get_state( zcl_prc_demo_idoc_settings=>co_id-process_module )-found = abap_false.
      r_error = maintain( i_id      = zcl_prc_demo_idoc_settings=>co_id-process_module
                          i_action  = 'INS'
                          i_request = i_request ).
    ENDIF.

    IF r_error IS INITIAL.
      process_code-edivr2 = '6'.
      CLEAR process_code-evenid.
      r_error = call_maintenance( i_view    = 'VED2_TEDE2'
                                  i_action  = 'UPD'
                                  i_request = i_request
                                  i_entry   = process_code ).
    ENDIF.

    IF r_error IS INITIAL.
      " The change of the type clears the text
      r_error = call_maintenance( i_view    = 'VED2_TEDE2'
                                  i_action  = 'UPD'
                                  i_request = i_request
                                  i_entry   = process_code ).
    ELSE.
      " Not with the wrong type: the report would treat it as a setting of somebody else
      process_code-edivr2 = '5'.
      process_code-evenid = process.
      call_maintenance( i_view    = 'VED2_TEDE2'
                        i_action  = 'DEL'
                        i_request = i_request
                        i_entry   = process_code ).
    ENDIF.
  ENDMETHOD.


  METHOD maintain.
    IF i_id = zcl_prc_demo_idoc_settings=>co_id-process_code AND i_action = 'INS'.
      r_error = create_process_code( i_request ).
      RETURN.
    ENDIF.

    CASE i_id.
      WHEN zcl_prc_demo_idoc_settings=>co_id-message_type.
        r_error = call_maintenance( i_view    = 'VEDI_EDMSG'
                                    i_action  = i_action
                                    i_request = i_request
                                    i_entry   = VALUE vedi_edmsg( msgtyp = co_message_type
                                                                  descrp = co_text ) ).
      WHEN zcl_prc_demo_idoc_settings=>co_id-idoc_type.
        r_error = call_maintenance( i_view    = 'EDIMSG'
                                    i_action  = i_action
                                    i_request = i_request
                                    i_entry   = VALUE edimsg( mestyp   = co_message_type
                                                              idoctyp  = co_idoc_type
                                                              released = sy-saprl ) ).
      WHEN zcl_prc_demo_idoc_settings=>co_id-function_module.
        r_error = call_maintenance( i_view    = 'VEDIEDIFCT'
                                    i_action  = i_action
                                    i_request = i_request
                                    i_entry   = VALUE vediedifct( fctnam  = zcl_prc_demo_idoc_settings=>co_function
                                                                  fctvrs  = 'F'
                                                                  idoctyp = co_idoc_type
                                                                  mestyp  = co_message_type
                                                                  direct  = '2' ) ).
      WHEN zcl_prc_demo_idoc_settings=>co_id-input_type.
        r_error = call_maintenance( i_view    = 'V_TBD51'
                                    i_action  = i_action
                                    i_request = i_request
                                    i_entry   = VALUE v_tbd51( funcname   = zcl_prc_demo_idoc_settings=>co_function
                                                               input_type = '0' ) ).
      WHEN zcl_prc_demo_idoc_settings=>co_id-process_code.
        r_error = call_maintenance( i_view    = 'VED2_TEDE2'
                                    i_action  = i_action
                                    i_request = i_request
                                    i_entry   = VALUE ved2_tede2( mandt  = sy-mandt
                                                                  evcode = zcl_prc_demo_idoc_settings=>co_process_code
                                                                  edivr2 = '6'
                                                                  descrp = co_text ) ).
      WHEN zcl_prc_demo_idoc_settings=>co_id-process_module.
        " Events and object types as in the process codes of SAP, e.g. BAPI
        r_error = call_maintenance( i_view    = 'TBD52'
                                    i_action  = i_action
                                    i_request = i_request
                                    i_entry   = VALUE tbd52( mandt      = sy-mandt
                                                             evcode     = zcl_prc_demo_idoc_settings=>co_process_code
                                                             funcname   = zcl_prc_demo_idoc_settings=>co_function
                                                             event_type = 'INPUTERROROCCURRED'
                                                             mass_event = 'MASSINPUTFINISHED'
                                                             packetobjt = 'IDOCPACKET'
                                                             idocobjtyp = 'IDOCAPPL'
                                                             event_end  = 'INPUTFINISHED' ) ).
      WHEN zcl_prc_demo_idoc_settings=>co_id-logical_system.
        r_error = call_maintenance( i_view    = 'V_TBDLS'
                                    i_action  = i_action
                                    i_request = i_request
                                    i_entry   = VALUE v_tbdls( logsys = co_sender
                                                               stext  = co_sender_text ) ).
    ENDCASE.
  ENDMETHOD.


  METHOD call_maintenance.
    DATA entry TYPE REF TO data.

    CREATE DATA entry LIKE i_entry.
    ASSIGN entry->* TO FIELD-SYMBOL(<entry>).
    <entry> = i_entry.

    " error_message: messages of the maintenance come back instead of a popup
    CALL FUNCTION 'VIEW_MAINTENANCE_SINGLE_ENTRY'
      EXPORTING
        action                       = i_action
        corr_number                  = i_request
        view_name                    = i_view
        no_warning_for_clientindep   = abap_true
        suppressdialog               = abap_true
      CHANGING
        entry                        = <entry>
      EXCEPTIONS
        entry_already_exists         = 1
        entry_not_found              = 2
        client_reference             = 3
        foreign_lock                 = 4
        invalid_action               = 5
        no_clientindependent_auth    = 6
        no_database_function         = 7
        no_editor_function           = 8
        no_show_auth                 = 9
        no_tvdir_entry               = 10
        no_upd_auth                  = 11
        system_failure               = 12
        unknown_field_in_dba_sellist = 13
        view_not_found               = 14
        error_message                = 15
        OTHERS                       = 16.
    r_error = finish( sy-subrc ).
  ENDMETHOD.


  METHOD create_partner.
    CALL FUNCTION 'EDI_AGREE_PARTNER_INSERT'
      EXPORTING
        rec_edpp1           = VALUE edpp1( mandt  = sy-mandt
                                           parnum = co_sender
                                           partyp = co_partner_type
                                           matlvl = 'A'
                                           usrtyp = 'US'
                                           usrkey = sy-uname
                                           usrlng = sy-langu )
      EXCEPTIONS
        db_error            = 1
        entry_already_exist = 2
        parameter_error     = 3
        error_message       = 4
        OTHERS              = 5.
    r_error = finish( sy-subrc ).
  ENDMETHOD.


  METHOD create_partner_inbound.
    CALL FUNCTION 'EDI_AGREE_IN_MESSTYPE_INSERT'
      EXPORTING
        rec_edp21           = VALUE edp21( mandt  = sy-mandt
                                           sndprn = co_sender
                                           sndprt = co_partner_type
                                           mestyp = co_message_type
                                           evcode = zcl_prc_demo_idoc_settings=>co_process_code
                                           synchk = abap_true
                                           inmod  = '1'
                                           usrtyp = 'US'
                                           usrkey = sy-uname
                                           usrlng = sy-langu )
      EXCEPTIONS
        db_error            = 1
        entry_already_exist = 2
        parameter_error     = 3
        error_message       = 4
        OTHERS              = 5.
    r_error = finish( sy-subrc ).
  ENDMETHOD.


  METHOD delete_partner.
    CALL FUNCTION 'EDI_AGREE_PARTNER_DELETE'
      EXPORTING
        rec_edkp1       = VALUE edkp1( mandt  = sy-mandt
                                       parnum = co_sender
                                       partyp = co_partner_type )
      EXCEPTIONS
        db_error        = 1
        entry_not_exist = 2
        error_message   = 3
        OTHERS          = 4.
    r_error = finish( sy-subrc ).
  ENDMETHOD.


  METHOD delete_partner_inbound.
    CALL FUNCTION 'EDI_AGREE_IN_MESSTYPE_DELETE'
      EXPORTING
        rec_edk21       = VALUE edk21( mandt  = sy-mandt
                                       sndprn = co_sender
                                       sndprt = co_partner_type
                                       mestyp = co_message_type )
      EXCEPTIONS
        db_error        = 1
        entry_not_exist = 2
        error_message   = 3
        OTHERS          = 4.
    r_error = finish( sy-subrc ).
  ENDMETHOD.


  METHOD finish.
    IF i_subrc = 0.
      COMMIT WORK AND WAIT.
      RETURN.
    ENDIF.

    IF sy-msgid IS NOT INITIAL.
      MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno
              WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4
              INTO r_error.
    ENDIF.
    r_error = |{ r_error } ({ i_subrc })|.
    ROLLBACK WORK.                                     "#EC CI_ROLLBACK
  ENDMETHOD.

ENDCLASS.
