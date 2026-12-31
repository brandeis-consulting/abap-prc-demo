"! Access to the settings in the system, replaced in the unit tests
INTERFACE lif_access.
  TYPES: BEGIN OF ty_state,
           found  TYPE abap_bool,
           values TYPE string,
         END OF ty_state.
  TYPES: BEGIN OF ty_client,
           cccategory TYPE t000-cccategory,
           cccoractiv TYPE t000-cccoractiv,
           ccnocliind TYPE t000-ccnocliind,
         END OF ty_client.

  METHODS get_client RETURNING VALUE(r_client) TYPE ty_client.
  "! @parameter i_type | K: workbench, W: customizing
  METHODS is_request_open IMPORTING i_request     TYPE e070-trkorr
                                    i_type        TYPE e070-trfunction
                          RETURNING VALUE(r_open) TYPE abap_bool.
  "! @parameter i_view    | Initial: partner profile
  "! @parameter r_missing | Initial: authorized
  METHODS get_missing_authority IMPORTING i_view           TYPE dd02v-tabname
                                RETURNING VALUE(r_missing) TYPE string.
  METHODS get_state IMPORTING i_id           TYPE i
                    RETURNING VALUE(r_state) TYPE ty_state.
  "! Something needs this setting
  "! @parameter i_ignore_demo | Look only for settings that are not from the demo
  METHODS is_in_use IMPORTING i_id            TYPE i
                              i_ignore_demo   TYPE abap_bool
                    RETURNING VALUE(r_in_use) TYPE abap_bool.
  "! @parameter i_own_session | Run the maintenance of SAP in a session of its own
  "! @parameter r_error       | Message of SAP, initial if there is none
  METHODS create IMPORTING i_id           TYPE i
                           i_request      TYPE e070-trkorr
                           i_own_session  TYPE abap_bool
                 RETURNING VALUE(r_error) TYPE string.
  METHODS delete IMPORTING i_id           TYPE i
                           i_request      TYPE e070-trkorr
                           i_own_session  TYPE abap_bool
                 RETURNING VALUE(r_error) TYPE string.
ENDINTERFACE.
