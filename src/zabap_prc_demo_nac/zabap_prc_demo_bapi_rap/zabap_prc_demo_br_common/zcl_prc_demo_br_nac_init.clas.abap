"! <p class="shorttext synchronized">BAPI &amp; RAP: Reset of the Standard ABAP scenarios (C1)</p>
"!
"! Demo only. Scenarios 2 and 3 are Standard ABAP (BAPI test run in a validation),
"! so their tables cannot be reset from the ABAP Cloud init class directly.
"! Released with contract C1 and called by ZCL_PRC_DEMO_BR_INIT. No COMMIT WORK.
CLASS zcl_prc_demo_br_nac_init DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    "! Deletes the orders and drafts of scenario 3 and the drafts of scenario 2
    CLASS-METHODS reset.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_prc_demo_br_nac_init IMPLEMENTATION.

  METHOD reset.
    " Reset of the demo data: all rows are deleted on purpose.
    " Scenario 2: drafts (the documents belong to the BAPI); scenario 3: orders and drafts
    DELETE FROM zprc_demo_brp_d.                         "#EC CI_NOWHERE
    DELETE FROM zprc_demo_brs.                           "#EC CI_NOWHERE
    DELETE FROM zprc_demo_brs_d.                         "#EC CI_NOWHERE
  ENDMETHOD.

ENDCLASS.
