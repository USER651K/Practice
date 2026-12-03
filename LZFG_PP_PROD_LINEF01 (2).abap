*----------------------------------------------------------------------*
***INCLUDE LZFG_PP_PROD_LINEF01.
*----------------------------------------------------------------------*
* BA-5396 - Function group ZFG_PP_PROD_LINE holds 2 table maintenances:
*  ZTPP_ADD_PRODLINE (TCode ZPP_ADD_PRODLINE) - Production line master
*    ZF_VALIDATE_ADD_PRODLINE    : field checks, screen PAI
*    ZF_BEFORE_SAVE_ADD_PRODLINE : TMG event 01
*  ZTPP_PROD_LINE (TCode ZPP_PROD_LINE) - Plant/Order Type/Line combos
*    ZF_VALIDATE_ENTRY           : field checks, screen PAI
*    ZF_BEFORE_SAVE              : TMG event 01
*----------------------------------------------------------------------*
***BOC--UJWAL--03.12.2026 BA-5396

*&---------------------------------------------------------------------*
*& Form ZF_VALIDATE_ADD_PRODLINE
*&---------------------------------------------------------------------*
*  Line  : mandatory, only 0-9 / A-Z
*  Desc. : mandatory
*----------------------------------------------------------------------*
FORM zf_validate_add_prodline.

  CONSTANTS: lc_allowed TYPE char36 VALUE '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ',
             lc_msg_e   TYPE char1  VALUE 'E'.

  DATA lv_msg TYPE string.

* Row cleared completely by the user -> nothing to validate
  IF ztpp_add_prodline-prod_line      IS INITIAL
 AND ztpp_add_prodline-prod_line_desc IS INITIAL.
    RETURN.
  ENDIF.

  IF ztpp_add_prodline-prod_line IS INITIAL.
    lv_msg = 'Enter Production Line'(e05).
    MESSAGE lv_msg TYPE lc_msg_e.
  ENDIF.

  IF ztpp_add_prodline-prod_line CN lc_allowed.
    lv_msg = 'Production Line must be a digit 0-9 or a letter A-Z'(e08).
    MESSAGE lv_msg TYPE lc_msg_e.
  ENDIF.

  IF ztpp_add_prodline-prod_line_desc IS INITIAL.
    lv_msg = 'Enter Production Line Description'(e09).
    MESSAGE lv_msg TYPE lc_msg_e.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form ZF_BEFORE_SAVE_ADD_PRODLINE   (TMG Event 01 of ZTPP_ADD_PRODLINE)
*&---------------------------------------------------------------------*
*  1) Deleted lines still used in ZTPP_PROD_LINE -> save cancelled
*  2) New lines     -> ERNAM, ERDAT, ERZEIT
*  3) Changed text  -> copied to ZTPP_PROD_LINE-PROD_LINE_DESC
*----------------------------------------------------------------------*
FORM zf_before_save_add_prodline.

  CONSTANTS: lc_x     TYPE char1 VALUE 'X',
             lc_msg_s TYPE char1 VALUE 'S',
             lc_msg_e TYPE char1 VALUE 'E',
             lc_ph1   TYPE char2 VALUE '&1'.

  DATA: lv_index TYPE sy-tabix,
        lv_line  TYPE ztpp_add_prodline-prod_line,
        lv_desc  TYPE ztpp_add_prodline-prod_line_desc,
        lv_used  TYPE ztpp_prod_line-prod_line,
        lv_msg   TYPE string.

  FIELD-SYMBOLS: <lv_line>   TYPE any,
                 <lv_desc>   TYPE any,
                 <lv_ernam>  TYPE any,
                 <lv_erdat>  TYPE any,
                 <lv_erzeit> TYPE any.

* 1) Deletion check
  LOOP AT total.
    CHECK <action> = geloescht OR <action> = update_geloescht.

    ASSIGN COMPONENT 'PROD_LINE' OF STRUCTURE <vim_total_struc> TO <lv_line>.
    CHECK sy-subrc = 0.
    lv_line = <lv_line>.

    CLEAR lv_used.
    SELECT prod_line
      FROM ztpp_prod_line
      UP TO 1 ROWS
      INTO lv_used
      WHERE prod_line = lv_line.
    ENDSELECT.
    IF sy-subrc = 0.
      lv_msg = 'Line &1 is used in ZPP_PROD_LINE. Delete those entries first'(e07).
      REPLACE FIRST OCCURRENCE OF lc_ph1 IN lv_msg WITH lv_line.
      MESSAGE lv_msg TYPE lc_msg_s DISPLAY LIKE lc_msg_e.
      vim_abort_saving = lc_x.
      sy-subrc = 4.
      RETURN.
    ENDIF.
  ENDLOOP.

* 2) + 3) New / changed entries
  LOOP AT total.
    CHECK <action> = neuer_eintrag OR <action> = aendern.

    ASSIGN COMPONENT 'PROD_LINE'      OF STRUCTURE <vim_total_struc> TO <lv_line>.
    CHECK sy-subrc = 0.
    ASSIGN COMPONENT 'PROD_LINE_DESC' OF STRUCTURE <vim_total_struc> TO <lv_desc>.
    CHECK sy-subrc = 0.

    IF <action> = neuer_eintrag.
      ASSIGN COMPONENT 'ERNAM'  OF STRUCTURE <vim_total_struc> TO <lv_ernam>.
      CHECK sy-subrc = 0.
      ASSIGN COMPONENT 'ERDAT'  OF STRUCTURE <vim_total_struc> TO <lv_erdat>.
      CHECK sy-subrc = 0.
      ASSIGN COMPONENT 'ERZEIT' OF STRUCTURE <vim_total_struc> TO <lv_erzeit>.
      CHECK sy-subrc = 0.

      <lv_ernam>  = sy-uname.
      <lv_erdat>  = sy-datum.
      <lv_erzeit> = sy-uzeit.
    ELSE.
*     Keep the copied description in the combination table in sync
      lv_line = <lv_line>.
      lv_desc = <lv_desc>.
      UPDATE ztpp_prod_line
         SET prod_line_desc = lv_desc
       WHERE prod_line = lv_line.
    ENDIF.

    MODIFY total.

    READ TABLE extract WITH KEY <vim_xtotal_key>.
    IF sy-subrc = 0.
      lv_index = sy-tabix.
      extract  = total.
      MODIFY extract INDEX lv_index.
    ENDIF.
  ENDLOOP.

  sy-subrc = 0.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form ZF_VALIDATE_ENTRY
*&---------------------------------------------------------------------*
*  Plant      -> must exist in T001W
*  Order Type -> must exist in T003O with AUTYP = 10 (PP production order)
*  Line       -> must exist in ZTPP_ADD_PRODLINE
*  All key fields mandatory
*----------------------------------------------------------------------*
FORM zf_validate_entry.

  CONSTANTS: lc_autyp_pp TYPE t003o-autyp VALUE '10',
             lc_ph1      TYPE char2       VALUE '&1',
             lc_msg_e    TYPE char1       VALUE 'E'.

  DATA: lv_werks TYPE t001w-werks,
        lv_auart TYPE t003o-auart,
        lv_line  TYPE ztpp_add_prodline-prod_line,
        lv_msg   TYPE string.

* Row cleared completely by the user -> nothing to validate
  IF ztpp_prod_line-werks     IS INITIAL
 AND ztpp_prod_line-auart     IS INITIAL
 AND ztpp_prod_line-prod_line IS INITIAL.
    RETURN.
  ENDIF.

* Mandatory checks
  IF ztpp_prod_line-werks IS INITIAL.
    lv_msg = 'Enter Plant'(e03).
    MESSAGE lv_msg TYPE lc_msg_e.
  ENDIF.

  IF ztpp_prod_line-auart IS INITIAL.
    lv_msg = 'Enter Order Type'(e04).
    MESSAGE lv_msg TYPE lc_msg_e.
  ENDIF.

  IF ztpp_prod_line-prod_line IS INITIAL.
    lv_msg = 'Enter Production Line'(e05).
    MESSAGE lv_msg TYPE lc_msg_e.
  ENDIF.

* Plant validation against T001W
  SELECT SINGLE werks
    FROM t001w
    INTO lv_werks
    WHERE werks = ztpp_prod_line-werks.
  IF sy-subrc <> 0.
    lv_msg = 'Plant &1 does not exist'(e01).
    REPLACE FIRST OCCURRENCE OF lc_ph1 IN lv_msg WITH ztpp_prod_line-werks.
    MESSAGE lv_msg TYPE lc_msg_e.
  ENDIF.

* Order type validation against T003O, AUTYP = 10 (PP Production Order)
  SELECT SINGLE auart
    FROM t003o
    INTO lv_auart
    WHERE auart = ztpp_prod_line-auart
      AND autyp = lc_autyp_pp.
  IF sy-subrc <> 0.
    lv_msg = 'Order Type &1 does not exist'(e02).
    REPLACE FIRST OCCURRENCE OF lc_ph1 IN lv_msg WITH ztpp_prod_line-auart.
    MESSAGE lv_msg TYPE lc_msg_e.
  ENDIF.

* Production line validation against line master
  SELECT SINGLE prod_line
    FROM ztpp_add_prodline
    INTO lv_line
    WHERE prod_line = ztpp_prod_line-prod_line.
  IF sy-subrc <> 0.
    lv_msg = 'Production Line &1 does not exist'(e06).
    REPLACE FIRST OCCURRENCE OF lc_ph1 IN lv_msg WITH ztpp_prod_line-prod_line.
    MESSAGE lv_msg TYPE lc_msg_e.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form ZF_BEFORE_SAVE   (TMG Event 01 of ZTPP_PROD_LINE)
*&---------------------------------------------------------------------*
*  For new entries fill PROD_LINE_DESC (from ZTPP_ADD_PRODLINE),
*  ERNAM, ERDAT, ERZEIT
*----------------------------------------------------------------------*
FORM zf_before_save.

  TYPES: BEGIN OF lty_mstr,
           prod_line      TYPE ztpp_add_prodline-prod_line,
           prod_line_desc TYPE ztpp_add_prodline-prod_line_desc,
         END OF lty_mstr.

  DATA: lv_index TYPE sy-tabix,
        lt_mstr  TYPE STANDARD TABLE OF lty_mstr,
        ls_mstr  TYPE lty_mstr.

  FIELD-SYMBOLS: <lv_line>   TYPE any,
                 <lv_desc>   TYPE any,
                 <lv_ernam>  TYPE any,
                 <lv_erdat>  TYPE any,
                 <lv_erzeit> TYPE any.

  SELECT prod_line prod_line_desc
    FROM ztpp_add_prodline
    INTO TABLE lt_mstr.
  SORT lt_mstr BY prod_line.

  LOOP AT total.
    CHECK <action> = neuer_eintrag.

    ASSIGN COMPONENT 'PROD_LINE'      OF STRUCTURE <vim_total_struc> TO <lv_line>.
    CHECK sy-subrc = 0.
    ASSIGN COMPONENT 'PROD_LINE_DESC' OF STRUCTURE <vim_total_struc> TO <lv_desc>.
    CHECK sy-subrc = 0.
    ASSIGN COMPONENT 'ERNAM'          OF STRUCTURE <vim_total_struc> TO <lv_ernam>.
    CHECK sy-subrc = 0.
    ASSIGN COMPONENT 'ERDAT'          OF STRUCTURE <vim_total_struc> TO <lv_erdat>.
    CHECK sy-subrc = 0.
    ASSIGN COMPONENT 'ERZEIT'         OF STRUCTURE <vim_total_struc> TO <lv_erzeit>.
    CHECK sy-subrc = 0.

*   Production line description from line master
    CLEAR <lv_desc>.
    READ TABLE lt_mstr INTO ls_mstr
         WITH KEY prod_line = <lv_line>
         BINARY SEARCH.
    IF sy-subrc = 0.
      <lv_desc> = ls_mstr-prod_line_desc.
    ENDIF.

*   Created by / on / at
    <lv_ernam>  = sy-uname.
    <lv_erdat>  = sy-datum.
    <lv_erzeit> = sy-uzeit.

    MODIFY total.

*   Keep EXTRACT in sync so the values are shown after save
    READ TABLE extract WITH KEY <vim_xtotal_key>.
    IF sy-subrc = 0.
      lv_index = sy-tabix.
      extract  = total.
      MODIFY extract INDEX lv_index.
    ENDIF.
  ENDLOOP.

  sy-subrc = 0.

ENDFORM.
***EOC--UJWAL--03.12.2026 BA-5396
