FUNCTION z_prc_demo_rfc_receive_equi.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(I_SENDER) TYPE  ZPRC_DEMO_EQIN-SENDER
*"     VALUE(I_MESSAGE_NUMBER) TYPE  ZPRC_DEMO_EQIN-MESSAGE_NUMBER OPTIONAL
*"     VALUE(I_EQUIPMENT) TYPE  ZPRC_DEMO_T_INBOUNDEQUI
*"  EXPORTING
*"     VALUE(E_RETURN) TYPE  BAPIRET2
*"----------------------------------------------------------------------
  " Remote-enabled: other systems send their equipment here. It is only stored, the
  " checks run in the ABAP-PRC process afterwards. Type S in E_RETURN: everything is
  " stored. Type E: nothing is, the sender repeats the call. With a message number,
  " a repeated call is not stored twice.
  CLEAR e_return.

  " The class checks no authorization, and whether SAP checks S_RFC for a remote call
  " depends on the system settings. So it is checked here in any case.
  AUTHORITY-CHECK OBJECT 'S_RFC'
    ID 'RFC_TYPE' FIELD 'FUNC'
    ID 'RFC_NAME' FIELD 'Z_PRC_DEMO_RFC_RECEIVE_EQUI'
    ID 'ACTVT'    FIELD '16'.
  IF sy-subrc <> 0.
    AUTHORITY-CHECK OBJECT 'S_RFC'
      ID 'RFC_TYPE' FIELD 'FUGR'
      ID 'RFC_NAME' FIELD 'ZPRC_DEMO_RFC'
      ID 'ACTVT'    FIELD '16'.
  ENDIF.

  IF sy-subrc <> 0.
    MESSAGE e026(zprc_demo_api_equi) INTO DATA(text).
  ELSEIF i_equipment IS INITIAL.
    MESSAGE e024(zprc_demo_api_equi) INTO text.
  ELSEIF zcl_prc_demo_inboundequi=>receive( i_sender         = i_sender
                                            i_message_number = i_message_number
                                            i_equipment      = CORRESPONDING #( i_equipment ) ) = abap_true.
    MESSAGE s023(zprc_demo_api_equi) WITH |{ lines( i_equipment ) }| INTO text.
  ELSE.
    MESSAGE e025(zprc_demo_api_equi) INTO text.
  ENDIF.

  e_return = VALUE #( type       = sy-msgty
                      id         = sy-msgid
                      number     = sy-msgno
                      message    = text
                      message_v1 = sy-msgv1 ).
ENDFUNCTION.
