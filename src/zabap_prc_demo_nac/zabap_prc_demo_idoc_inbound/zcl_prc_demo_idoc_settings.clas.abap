"! <p class="shorttext synchronized">ABAP-PRC Demo: IDoc settings of the demo</p>
"!
"! The nine settings that the IDoc demo needs. They are customizing, so they do not
"! come with the installation. Used by the report ZPRC_DEMO_IDOC_SETTINGS.
"!
"! Only keys of the demo are created. A key that exists with other values is never
"! changed or deleted. The rows are written by SAP's own function modules, never by a
"! direct table change.
CLASS zcl_prc_demo_idoc_settings DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES ty_status TYPE c LENGTH 1.
    TYPES ty_blocker_code TYPE c LENGTH 1.

    TYPES: BEGIN OF ty_setting,
             id          TYPE i,
             transaction TYPE tcode,
             view        TYPE dd02v-tabname,
             "! What the setting connects, as shown to the user
             key         TYPE string,
             "! Expected values of the fields that decide how the demo works
             values      TYPE string,
             all_clients TYPE abap_bool,
             status      TYPE ty_status,
             message     TYPE string,
           END OF ty_setting.
    TYPES tt_setting TYPE STANDARD TABLE OF ty_setting WITH EMPTY KEY.

    TYPES: BEGIN OF ty_blocker,
             code   TYPE ty_blocker_code,
             detail TYPE string,
           END OF ty_blocker.
    TYPES tt_blocker TYPE STANDARD TABLE OF ty_blocker WITH EMPTY KEY.

    " Only needed if the client records changes
    TYPES: BEGIN OF ty_requests,
             "! Workbench request for the settings of all clients
             workbench   TYPE e070-trkorr,
             "! Customizing request for the settings of this client
             customizing TYPE e070-trkorr,
           END OF ty_requests.

    " The order for maintenance by hand; removal runs backwards. Creation takes the
    " order of GET_SETTINGS
    CONSTANTS: BEGIN OF co_id,
                 message_type    TYPE i VALUE 1,
                 idoc_type       TYPE i VALUE 2,
                 function_module TYPE i VALUE 3,
                 input_type      TYPE i VALUE 4,
                 process_code    TYPE i VALUE 5,
                 process_module  TYPE i VALUE 6,
                 logical_system  TYPE i VALUE 7,
                 partner         TYPE i VALUE 8,
                 partner_inbound TYPE i VALUE 9,
               END OF co_id.

    CONSTANTS: BEGIN OF co_status,
                 to_create   TYPE ty_status VALUE 'C',
                 created     TYPE ty_status VALUE 'D',
                 exists      TYPE ty_status VALUE 'E',
                 differs     TYPE ty_status VALUE 'X',
                 to_remove   TYPE ty_status VALUE 'R',
                 removed     TYPE ty_status VALUE 'S',
                 missing     TYPE ty_status VALUE 'M',
                 kept        TYPE ty_status VALUE 'K',
                 in_use      TYPE ty_status VALUE 'U',
                 failed      TYPE ty_status VALUE 'F',
                 not_reached TYPE ty_status VALUE 'N',
               END OF co_status.

    CONSTANTS: BEGIN OF co_blocker,
                 productive_client   TYPE ty_blocker_code VALUE 'P',
                 client_closed       TYPE ty_blocker_code VALUE 'C',
                 all_clients_closed  TYPE ty_blocker_code VALUE 'A',
                 workbench_missing   TYPE ty_blocker_code VALUE 'W',
                 customizing_missing TYPE ty_blocker_code VALUE 'M',
                 request_not_open    TYPE ty_blocker_code VALUE 'O',
                 no_authority        TYPE ty_blocker_code VALUE 'N',
               END OF co_blocker.

    CONSTANTS co_function     TYPE tfdir-funcname VALUE 'Z_PRC_DEMO_IDOC_INPUT_EQUI'.
    CONSTANTS co_process_code TYPE tede2-evcode VALUE 'ZPRC_DEMO_EQUIPMENT'.
    "! The report returns the message of a single setting here
    CONSTANTS co_memory_id    TYPE c LENGTH 30 VALUE 'ZPRC_DEMO_IDOC_SETTINGS'.

    METHODS constructor.

    "! Creates the settings
    "!
    "! @parameter i_go       | Without it nothing is changed: the result is the plan
    "! @parameter i_requests | Requests, needed if the client records changes
    "! @parameter i_only     | Only this setting, in the current session. Initial: all, one session each
    "! @parameter e_settings | The settings with their status
    "! @parameter e_blockers | Reasons why nothing can be changed
    METHODS create IMPORTING i_go       TYPE abap_bool
                             i_requests TYPE ty_requests OPTIONAL
                             i_only     TYPE i OPTIONAL
                   EXPORTING e_settings TYPE tt_setting
                             e_blockers TYPE tt_blocker.

    "! Removes the settings again
    "!
    "! @parameter i_logical_system | Remove the logical system too. Received IDocs name it as their sender
    METHODS remove IMPORTING i_go             TYPE abap_bool
                             i_logical_system TYPE abap_bool DEFAULT abap_false
                             i_requests       TYPE ty_requests OPTIONAL
                             i_only           TYPE i OPTIONAL
                   EXPORTING e_settings       TYPE tt_setting
                             e_blockers       TYPE tt_blocker.

  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA access TYPE REF TO lif_access.

    METHODS get_settings IMPORTING i_only            TYPE i
                         RETURNING VALUE(r_settings) TYPE tt_setting.
    METHODS get_blockers IMPORTING i_settings        TYPE tt_setting
                                   i_requests        TYPE ty_requests
                         RETURNING VALUE(r_blockers) TYPE tt_blocker.
ENDCLASS.



CLASS zcl_prc_demo_idoc_settings IMPLEMENTATION.

  METHOD constructor.
    access = NEW lcl_access( ).
  ENDMETHOD.


  METHOD create.
    CLEAR: e_settings, e_blockers.

    e_settings = get_settings( i_only ).
    LOOP AT e_settings ASSIGNING FIELD-SYMBOL(<setting>).
      DATA(state) = access->get_state( <setting>-id ).
      <setting>-status = COND #( WHEN state-found = abap_false            THEN co_status-to_create
                                 WHEN state-values = <setting>-values     THEN co_status-exists
                                 ELSE co_status-differs ).
      IF <setting>-status = co_status-differs.
        <setting>-message = state-values.
      ENDIF.
    ENDLOOP.

    e_blockers = get_blockers( i_settings = VALUE #( FOR s IN e_settings WHERE ( status = co_status-to_create ) ( s ) )
                               i_requests = i_requests ).
    " A foreign value under a key of the demo: the user decides, not the report
    IF i_go = abap_false OR e_blockers IS NOT INITIAL OR line_exists( e_settings[ status = co_status-differs ] ).
      RETURN.
    ENDIF.

    LOOP AT e_settings ASSIGNING <setting> WHERE status = co_status-to_create.
      IF line_exists( e_settings[ status = co_status-failed ] ).
        <setting>-status = co_status-not_reached.
        CONTINUE.
      ENDIF.
      <setting>-message = access->create( i_id          = <setting>-id
                                          i_request     = COND #( WHEN <setting>-all_clients = abap_true
                                                                  THEN i_requests-workbench
                                                                  ELSE i_requests-customizing )
                                          i_own_session = xsdbool( i_only IS INITIAL ) ).
      " Read again: the maintenance of SAP does not report every error
      state = access->get_state( <setting>-id ).
      <setting>-status = COND #( WHEN state-found = abap_true AND state-values = <setting>-values
                                 THEN co_status-created
                                 ELSE co_status-failed ).
    ENDLOOP.
  ENDMETHOD.


  METHOD remove.
    CLEAR: e_settings, e_blockers.

    e_settings = get_settings( i_only ).
    SORT e_settings BY id DESCENDING.
    LOOP AT e_settings ASSIGNING FIELD-SYMBOL(<setting>).
      DATA(state) = access->get_state( <setting>-id ).
      IF state-found = abap_false.
        <setting>-status = co_status-missing.
      ELSEIF state-values <> <setting>-values.
        <setting>-status  = co_status-differs.
        <setting>-message = state-values.
      ELSEIF <setting>-id = co_id-logical_system AND i_logical_system = abap_false.
        <setting>-status = co_status-kept.
      ELSEIF access->is_in_use( i_id = <setting>-id i_ignore_demo = abap_true ).
        <setting>-status = co_status-in_use.
      ELSE.
        <setting>-status = co_status-to_remove.
      ENDIF.
    ENDLOOP.

    e_blockers = get_blockers( i_settings = VALUE #( FOR s IN e_settings WHERE ( status = co_status-to_remove ) ( s ) )
                               i_requests = i_requests ).
    IF i_go = abap_false OR e_blockers IS NOT INITIAL.
      RETURN.
    ENDIF.

    LOOP AT e_settings ASSIGNING <setting> WHERE status = co_status-to_remove.
      IF line_exists( e_settings[ status = co_status-failed ] ).
        <setting>-status = co_status-not_reached.
        CONTINUE.
      ENDIF.
      " Now with the settings of the demo: one that was kept may still need this one
      IF access->is_in_use( i_id = <setting>-id i_ignore_demo = abap_false ).
        <setting>-status = co_status-in_use.
        CONTINUE.
      ENDIF.
      <setting>-message = access->delete( i_id          = <setting>-id
                                          i_request     = COND #( WHEN <setting>-all_clients = abap_true
                                                                  THEN i_requests-workbench
                                                                  ELSE i_requests-customizing )
                                          i_own_session = xsdbool( i_only IS INITIAL ) ).
      <setting>-status = COND #( WHEN access->get_state( <setting>-id )-found = abap_false
                                 THEN co_status-removed
                                 ELSE co_status-failed ).
    ENDLOOP.
  ENDMETHOD.


  METHOD get_settings.
    DATA(message_type) = |{ zcl_prc_demo_idoc_inbound=>co_message_type }|.
    DATA(idoc_type)    = |{ zcl_prc_demo_idoc_inbound=>co_idoc_type }|.
    DATA(sender)       = |{ zcl_prc_demo_idoc_init=>co_sender }|.

    " Values: texts, the release and the agent are left out. They depend on who created
    " the setting and when, and the demo works with others too.
    " Order: the function module of the process code comes before the process code. When
    " SAP saves a new process code, it starts the maintenance of TBD52 itself (report
    " RSETBD52), without a function module. In a job that ends with an error, unless the
    " row exists
    r_settings = VALUE #(
        ( id = co_id-message_type    transaction = 'WE81' view = 'VEDI_EDMSG' all_clients = abap_true
          key = message_type )
        ( id = co_id-idoc_type       transaction = 'WE82' view = 'EDIMSG'     all_clients = abap_true
          key = |{ message_type } / { idoc_type }| )
        ( id = co_id-function_module transaction = 'WE57' view = 'VEDIEDIFCT' all_clients = abap_true
          key = |{ co_function } / { message_type }| values = '2' )
        ( id = co_id-input_type      transaction = 'BD51' view = 'V_TBD51'    all_clients = abap_true
          key = |{ co_function }| values = '0' )
        ( id = co_id-process_module  transaction = 'BD67' view = 'TBD52'
          key = |{ co_process_code } / { co_function }|
          values = |{ co_function } / INPUTERROROCCURRED / MASSINPUTFINISHED / IDOCPACKET / IDOCAPPL / INPUTFINISHED| )
        ( id = co_id-process_code    transaction = 'WE42' view = 'VED2_TEDE2'
          key = |{ co_process_code }| values = '6' )
        ( id = co_id-logical_system  transaction = 'BD54' view = 'V_TBDLS'    all_clients = abap_true
          key = sender )
        ( id = co_id-partner         transaction = 'WE20'
          key = |LS { sender }| values = 'A' )
        ( id = co_id-partner_inbound transaction = 'WE20'
          key = |LS { sender } / { message_type }| values = |{ co_process_code } / X / 1| ) ).
    IF i_only IS NOT INITIAL.
      DELETE r_settings WHERE id <> i_only.
    ENDIF.
  ENDMETHOD.


  METHOD get_blockers.
    DATA(client) = access->get_client( ).

    IF client-cccategory = 'P'.
      APPEND VALUE #( code = co_blocker-productive_client ) TO r_blockers.
    ENDIF.
    IF client-cccoractiv = '2'.
      APPEND VALUE #( code = co_blocker-client_closed ) TO r_blockers.
    ENDIF.
    IF ( client-ccnocliind = '1' OR client-ccnocliind = '3' )
       AND line_exists( i_settings[ all_clients = abap_true ] ).
      APPEND VALUE #( code = co_blocker-all_clients_closed ) TO r_blockers.
    ENDIF.

    IF i_requests-workbench IS NOT INITIAL.
      IF access->is_request_open( i_request = i_requests-workbench i_type = 'K' ) = abap_false.
        APPEND VALUE #( code = co_blocker-request_not_open detail = |{ i_requests-workbench }| ) TO r_blockers.
      ENDIF.
    ELSEIF client-cccoractiv = '1' AND line_exists( i_settings[ all_clients = abap_true ] ).
      APPEND VALUE #( code = co_blocker-workbench_missing ) TO r_blockers.
    ENDIF.
    IF i_requests-customizing IS NOT INITIAL.
      IF access->is_request_open( i_request = i_requests-customizing i_type = 'W' ) = abap_false.
        APPEND VALUE #( code = co_blocker-request_not_open detail = |{ i_requests-customizing }| ) TO r_blockers.
      ENDIF.
    ELSEIF client-cccoractiv = '1' AND (    line_exists( i_settings[ id = co_id-process_code ] )
                                         OR line_exists( i_settings[ id = co_id-process_module ] ) ).
      APPEND VALUE #( code = co_blocker-customizing_missing ) TO r_blockers.
    ENDIF.

    LOOP AT i_settings INTO DATA(setting).
      DATA(missing) = access->get_missing_authority( i_view = setting-view ).
      IF missing IS NOT INITIAL AND NOT line_exists( r_blockers[ detail = missing ] ).
        APPEND VALUE #( code = co_blocker-no_authority detail = missing ) TO r_blockers.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
