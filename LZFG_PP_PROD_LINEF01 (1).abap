*----------------------------------------------------------------------*
***INCLUDE LZFG_PP_PROD_LINEF01.
*----------------------------------------------------------------------*
* TMG ZTPP_PROD_LINE (TCode ZPP_PROD_LINE) - BA-5396
*   ZF_VALIDATE_ENTRY : field checks, called from screen 0001 PAI
*   ZF_BEFORE_SAVE    : TMG event 01 (before saving data in database)
*----------------------------------------------------------------------*
***BOC--UJWAL--02.12.2026 BA-5396

*&---------------------------------------------------------------------*
*& Form ZF_VALIDATE_ENTRY
*&---------------------------------------------------------------------*
*  Plant      -> must exist in T001W
*  Order Type -> must exist in T003O with AUTYP = 10 (PP production order)
*  All key fields mandatory
*----------------------------------------------------------------------*
FORM zf_validate_entry.

  CONSTANTS: lc_autyp_pp TYPE t003o-autyp VALUE '10',
             lc_ph1      TYPE char2       VALUE '&1',
             lc_msg_e    TYPE char1       VALUE 'E'.

  DATA: lv_werks TYPE t001w-werks,
        lv_auart TYPE t003o-auart,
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

ENDFORM.

*&---------------------------------------------------------------------*
*& Form ZF_BEFORE_SAVE   (TMG Event 01)
*&---------------------------------------------------------------------*
*  For new entries fill:
*  PROD_LINE_DESC (short text of fixed value of domain ZDO_LINE),
*  ERNAM, ERDAT, ERZEIT
*----------------------------------------------------------------------*
FORM zf_before_save.

  CONSTANTS: lc_dom_line TYPE dd07l-domname VALUE 'ZDO_LINE',
             lc_x        TYPE char1         VALUE 'X',
             lc_lang_en  TYPE sy-langu      VALUE 'E'.

  DATA: lv_index    TYPE sy-tabix,
        lt_dd07v    TYPE STANDARD TABLE OF dd07v,
        lt_dd07v_en TYPE STANDARD TABLE OF dd07v,
        ls_dd07v    TYPE dd07v.

  FIELD-SYMBOLS: <lv_line>   TYPE any,
                 <lv_desc>   TYPE any,
                 <lv_ernam>  TYPE any,
                 <lv_erdat>  TYPE any,
                 <lv_erzeit> TYPE any.

* Domain fixed value texts - logon language
  CALL FUNCTION 'DD_DOMVALUES_GET'
    EXPORTING
      domname        = lc_dom_line
      text           = lc_x
      langu          = sy-langu
    TABLES
      dd07v_tab      = lt_dd07v
    EXCEPTIONS
      wrong_textflag = 1
      OTHERS         = 2.
  IF sy-subrc <> 0.
    REFRESH lt_dd07v.
  ENDIF.
  SORT lt_dd07v BY domvalue_l.

* Fallback - English
  IF sy-langu <> lc_lang_en.
    CALL FUNCTION 'DD_DOMVALUES_GET'
      EXPORTING
        domname        = lc_dom_line
        text           = lc_x
        langu          = lc_lang_en
      TABLES
        dd07v_tab      = lt_dd07v_en
      EXCEPTIONS
        wrong_textflag = 1
        OTHERS         = 2.
    IF sy-subrc <> 0.
      REFRESH lt_dd07v_en.
    ENDIF.
    SORT lt_dd07v_en BY domvalue_l.
  ENDIF.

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

*   Production line description from domain ZDO_LINE
    CLEAR <lv_desc>.
    READ TABLE lt_dd07v INTO ls_dd07v
         WITH KEY domvalue_l = <lv_line>
         BINARY SEARCH.
    IF sy-subrc = 0.
      <lv_desc> = ls_dd07v-ddtext.
    ENDIF.
    IF <lv_desc> IS INITIAL.
      READ TABLE lt_dd07v_en INTO ls_dd07v
           WITH KEY domvalue_l = <lv_line>
           BINARY SEARCH.
      IF sy-subrc = 0.
        <lv_desc> = ls_dd07v-ddtext.
      ENDIF.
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
***EOC--UJWAL--02.12.2026 BA-5396
