*&---------------------------------------------------------------------*
*& Report ZPRC_DEMO_IDOC_SETTINGS
*&---------------------------------------------------------------------*
*& Creates or removes the IDoc settings of the demo. Without P_GO it is
*& a test run. Not for productive systems.
*&---------------------------------------------------------------------*
REPORT zprc_demo_idoc_settings LINE-SIZE 200 NO STANDARD PAGE HEADING.

SELECTION-SCREEN BEGIN OF BLOCK act WITH FRAME TITLE TEXT-b01.
PARAMETERS p_create RADIOBUTTON GROUP act DEFAULT 'X'.
PARAMETERS p_remove RADIOBUTTON GROUP act.
PARAMETERS p_logsys AS CHECKBOX.
SELECTION-SCREEN COMMENT /1(79) TEXT-c01.
SELECTION-SCREEN END OF BLOCK act.

SELECTION-SCREEN BEGIN OF BLOCK run WITH FRAME TITLE TEXT-b02.
PARAMETERS p_trkorr TYPE e070-trkorr.
PARAMETERS p_trcust TYPE e070-trkorr.
SELECTION-SCREEN COMMENT /1(79) TEXT-c02.
PARAMETERS p_go AS CHECKBOX.
SELECTION-SCREEN COMMENT /1(79) TEXT-c03.
SELECTION-SCREEN END OF BLOCK run.

* Set only when the report starts itself for one setting
PARAMETERS p_only TYPE i NO-DISPLAY.


START-OF-SELECTION.
  PERFORM main.


FORM main.
  DATA settings TYPE zcl_prc_demo_idoc_settings=>tt_setting.
  DATA blockers TYPE zcl_prc_demo_idoc_settings=>tt_blocker.

  DATA(idoc_settings) = NEW zcl_prc_demo_idoc_settings( ).
  IF p_create = abap_true.
    idoc_settings->create( EXPORTING i_go       = p_go
                                     i_requests = VALUE #( workbench = p_trkorr customizing = p_trcust )
                                     i_only     = p_only
                           IMPORTING e_settings = settings
                                     e_blockers = blockers ).
  ELSEIF p_remove = abap_true.
    idoc_settings->remove( EXPORTING i_go             = p_go
                                     i_logical_system = p_logsys
                                     i_requests       = VALUE #( workbench = p_trkorr customizing = p_trcust )
                                     i_only           = p_only
                           IMPORTING e_settings       = settings
                                     e_blockers       = blockers ).
  ENDIF.

  IF p_only IS NOT INITIAL.
    READ TABLE settings INTO DATA(setting) INDEX 1.
    EXPORT message = setting-message TO MEMORY ID zcl_prc_demo_idoc_settings=>co_memory_id.
    RETURN.
  ENDIF.

  IF p_go = abap_true.
    WRITE / TEXT-h02.
  ELSE.
    WRITE / TEXT-h01.
  ENDIF.
  SKIP.
  PERFORM write_blockers USING blockers.
  PERFORM write_settings USING settings.
ENDFORM.


FORM write_blockers USING i_blockers TYPE zcl_prc_demo_idoc_settings=>tt_blocker.
  DATA text TYPE string.

  IF i_blockers IS INITIAL.
    RETURN.
  ENDIF.
  WRITE / TEXT-h03.
  LOOP AT i_blockers INTO DATA(blocker).
    CASE blocker-code.
      WHEN zcl_prc_demo_idoc_settings=>co_blocker-productive_client.
        text = TEXT-p01.
      WHEN zcl_prc_demo_idoc_settings=>co_blocker-client_closed.
        text = TEXT-p02.
      WHEN zcl_prc_demo_idoc_settings=>co_blocker-all_clients_closed.
        text = TEXT-p03.
      WHEN zcl_prc_demo_idoc_settings=>co_blocker-workbench_missing.
        text = TEXT-p04.
      WHEN zcl_prc_demo_idoc_settings=>co_blocker-customizing_missing.
        text = TEXT-p07.
      WHEN zcl_prc_demo_idoc_settings=>co_blocker-request_not_open.
        text = TEXT-p05.
      WHEN zcl_prc_demo_idoc_settings=>co_blocker-no_authority.
        text = TEXT-p06.
    ENDCASE.
    WRITE: / '-', text, blocker-detail.
  ENDLOOP.
  SKIP.
ENDFORM.


FORM write_settings USING i_settings TYPE zcl_prc_demo_idoc_settings=>tt_setting.
  DATA text TYPE string.
  DATA all_clients TYPE string.

  WRITE: / TEXT-t01, 5 TEXT-t02, 12 TEXT-t03, 74 TEXT-t04, 90 TEXT-t05.
  ULINE.
  LOOP AT i_settings INTO DATA(setting).
    CASE setting-status.
      WHEN zcl_prc_demo_idoc_settings=>co_status-to_create.
        text = TEXT-s01.
      WHEN zcl_prc_demo_idoc_settings=>co_status-created.
        text = TEXT-s02.
      WHEN zcl_prc_demo_idoc_settings=>co_status-exists.
        text = TEXT-s03.
      WHEN zcl_prc_demo_idoc_settings=>co_status-differs.
        text = TEXT-s04.
      WHEN zcl_prc_demo_idoc_settings=>co_status-to_remove.
        text = TEXT-s05.
      WHEN zcl_prc_demo_idoc_settings=>co_status-removed.
        text = TEXT-s06.
      WHEN zcl_prc_demo_idoc_settings=>co_status-missing.
        text = TEXT-s07.
      WHEN zcl_prc_demo_idoc_settings=>co_status-kept.
        text = TEXT-s08.
      WHEN zcl_prc_demo_idoc_settings=>co_status-in_use.
        text = TEXT-s09.
      WHEN zcl_prc_demo_idoc_settings=>co_status-failed.
        text = TEXT-s10.
      WHEN zcl_prc_demo_idoc_settings=>co_status-not_reached.
        text = TEXT-s11.
    ENDCASE.
    IF setting-all_clients = abap_true.
      all_clients = TEXT-a01.
    ELSE.
      all_clients = sy-mandt.
    ENDIF.
    WRITE: / setting-id LEFT-JUSTIFIED NO-GAP, 5 setting-transaction(4), 12 setting-key, 74 all_clients, 90 text.
    IF setting-message IS NOT INITIAL.
      WRITE / setting-message UNDER text.
    ENDIF.
  ENDLOOP.
  SKIP.

  IF p_go = abap_false.
    WRITE / TEXT-f01.
  ENDIF.
  LOOP AT i_settings TRANSPORTING NO FIELDS
       WHERE status = zcl_prc_demo_idoc_settings=>co_status-failed
          OR status = zcl_prc_demo_idoc_settings=>co_status-not_reached
          OR status = zcl_prc_demo_idoc_settings=>co_status-differs.
    WRITE / TEXT-f02.
    EXIT.
  ENDLOOP.
ENDFORM.
