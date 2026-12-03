*----------------------------------------------------------------------*
* CONTINGENCY ONLY - use this ONLY if, after TR-B, the CO11N "Line"
* dropdown (AFRU-ZZLINE on SAPLXCOF screen 0910) comes up EMPTY in DEV.
* Normally the dropdown is filled from search help ZSH_PROD_LINE
* (assigned to data element ZZ_LINE) and no code is needed.
*----------------------------------------------------------------------*
* 1) SE51 SAPLXCOF / 0910 -> element AFRU-ZZLINE -> attribute
*    "Value list" = A (From program)
* 2) Flow logic of 0910, PROCESS BEFORE OUTPUT - add:
*      MODULE zm_fill_line_listbox.
* 3) Module (in an existing ZXCOF O-include, e.g. ZXCOFO01):
*    If TYPE-POOLS vrm is not yet declared, add it to ZXCOFTOP:
*      TYPE-POOLS: vrm.
*----------------------------------------------------------------------*
***BOC--UJWAL--03.12.2026 BA-5396
MODULE zm_fill_line_listbox OUTPUT.

  TYPES: BEGIN OF lty_mstr,
           prod_line      TYPE ztpp_add_prodline-prod_line,
           prod_line_desc TYPE ztpp_add_prodline-prod_line_desc,
         END OF lty_mstr.

  CONSTANTS lc_fld_line TYPE vrm_id VALUE 'AFRU-ZZLINE'.

  DATA: lt_mstr   TYPE STANDARD TABLE OF lty_mstr,
        ls_mstr   TYPE lty_mstr,
        lt_values TYPE vrm_values,
        ls_value  TYPE vrm_value.

  SELECT prod_line prod_line_desc
    FROM ztpp_add_prodline
    INTO TABLE lt_mstr.
  SORT lt_mstr BY prod_line.

  LOOP AT lt_mstr INTO ls_mstr.
    CLEAR ls_value.
    ls_value-key  = ls_mstr-prod_line.
    ls_value-text = ls_mstr-prod_line_desc.
    APPEND ls_value TO lt_values.
  ENDLOOP.

  CALL FUNCTION 'VRM_SET_VALUES'
    EXPORTING
      id              = lc_fld_line
      values          = lt_values
    EXCEPTIONS
      id_illegal_name = 1
      OTHERS          = 2.
  IF sy-subrc <> 0.
*   Dropdown stays empty - no dump, CO11N continues
  ENDIF.

ENDMODULE.
***EOC--UJWAL--03.12.2026 BA-5396
