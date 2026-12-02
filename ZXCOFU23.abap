*&---------------------------------------------------------------------*
*& Include          ZXCOFU23
*& FM               EXIT_SAPLCORU_S_100  (CO11N - customer subscreen 0910)
*&---------------------------------------------------------------------*
*BREAK ltabap1.

***BOC--UJWAL--02.12.2026 BA-5396 New Production Line, Plant 3200
*----------------------------------------------------------------------*
* Order Type / Production Line combinations are no longer hard-coded.
* Allowed combinations are read from ZTPP_PROD_LINE (TCode ZPP_PROD_LINE).
* - Validation runs only if the order's Plant + Order Type has at least
*   one entry in ZTPP_PROD_LINE (unmaintained combinations: no check).
* - Wrong line entered -> message listing the allowed line(s) for the
*   Order Type / Plant, same message behaviour as before
*   (TYPE I DISPLAY LIKE E + cursor on AFRU-ZZLINE).
* Old logic (SR-75048 / BA-2221) kept below as comment.
*----------------------------------------------------------------------*
  TYPES: BEGIN OF lty_prod_line,
           prod_line      TYPE ztpp_prod_line-prod_line,
           prod_line_desc TYPE ztpp_prod_line-prod_line_desc,
         END OF lty_prod_line.

  CONSTANTS: lc_tcode_co11n TYPE sy-tcode       VALUE 'CO11N',
             lc_dom_line    TYPE dd07l-domname  VALUE 'ZDO_LINE',
             lc_fld_line    TYPE char15         VALUE 'AFRU-ZZLINE',
             lc_msg_e       TYPE char1          VALUE 'E',
             lc_msg_i       TYPE char1          VALUE 'I',
             lc_x           TYPE char1          VALUE 'X',
             lc_lang_en     TYPE sy-langu       VALUE 'E',
             lc_ph1         TYPE char2          VALUE '&1',
             lc_ph2         TYPE char2          VALUE '&2',
             lc_ph3         TYPE char2          VALUE '&3'.

  DATA: lv_auart     TYPE aufk-auart,
        lv_werks     TYPE aufk-werks,
        lv_lines     TYPE i,
        lv_text      TYPE val_text,
        lv_entry     TYPE string,
        lv_list      TYPE string,
        lv_msg       TYPE string,
        lt_prod_line TYPE STANDARD TABLE OF lty_prod_line,
        ls_prod_line TYPE lty_prod_line,
        lt_dd07v     TYPE STANDARD TABLE OF dd07v,
        lt_dd07v_en  TYPE STANDARD TABLE OF dd07v,
        ls_dd07v     TYPE dd07v.

  IF sy-tcode = lc_tcode_co11n
     AND afru-zzshift IS NOT INITIAL
     AND afru-zzline  IS NOT INITIAL.

    lv_auart = is_caufvd-auart.          "Order type
    lv_werks = is_caufvd-werks.          "Plant

*   Allowed production lines for Plant + Order Type
    SELECT prod_line prod_line_desc
      FROM ztpp_prod_line
      INTO TABLE lt_prod_line
      WHERE werks = lv_werks
        AND auart = lv_auart.

    IF sy-subrc = 0.
      SORT lt_prod_line BY prod_line.

      READ TABLE lt_prod_line TRANSPORTING NO FIELDS
           WITH KEY prod_line = afru-zzline
           BINARY SEARCH.

      IF sy-subrc <> 0.
*       Entered line not allowed -> build list of allowed lines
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

        LOOP AT lt_prod_line INTO ls_prod_line.
          CLEAR: lv_text, lv_entry.

*         Text in logon language -> English -> text stored in table
          READ TABLE lt_dd07v INTO ls_dd07v
               WITH KEY domvalue_l = ls_prod_line-prod_line
               BINARY SEARCH.
          IF sy-subrc = 0.
            lv_text = ls_dd07v-ddtext.
          ENDIF.

          IF lv_text IS INITIAL AND sy-langu <> lc_lang_en.
            IF lt_dd07v_en IS INITIAL.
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
            READ TABLE lt_dd07v_en INTO ls_dd07v
                 WITH KEY domvalue_l = ls_prod_line-prod_line
                 BINARY SEARCH.
            IF sy-subrc = 0.
              lv_text = ls_dd07v-ddtext.
            ENDIF.
          ENDIF.

          IF lv_text IS INITIAL.
            lv_text = ls_prod_line-prod_line_desc.
          ENDIF.

*         "1 UFLEX VOLUMETRIC"
          IF lv_text IS INITIAL.
            lv_entry = ls_prod_line-prod_line.
          ELSE.
            CONCATENATE ls_prod_line-prod_line lv_text
                   INTO lv_entry SEPARATED BY space.
          ENDIF.

*         "1 UFLEX VOLUMETRIC, 2 UFLEX MULTIHEAD"
          IF lv_list IS INITIAL.
            lv_list = lv_entry.
          ELSE.
            CONCATENATE lv_list lv_entry INTO lv_list SEPARATED BY `, `.
          ENDIF.
        ENDLOOP.

        DESCRIBE TABLE lt_prod_line LINES lv_lines.
        IF lv_lines = 1.
          lv_msg = 'Line &1 is allowed for Order Type &2, Plant &3.'(008).
        ELSE.
          lv_msg = 'Lines &1 are allowed for Order Type &2, Plant &3.'(009).
        ENDIF.

*       Replace &3/&2 first so a description can never hit a placeholder
        REPLACE FIRST OCCURRENCE OF lc_ph3 IN lv_msg WITH lv_werks.
        REPLACE FIRST OCCURRENCE OF lc_ph2 IN lv_msg WITH lv_auart.
        REPLACE FIRST OCCURRENCE OF lc_ph1 IN lv_msg WITH lv_list.

        MESSAGE lv_msg TYPE lc_msg_i DISPLAY LIKE lc_msg_e.
        SET CURSOR FIELD lc_fld_line.
      ENDIF.
    ENDIF.
  ENDIF.
***EOC--UJWAL--02.12.2026 BA-5396

***BOC--UJWAL--02.12.2026 BA-5396 Old hard-coded logic commented
*"BOC SA #SR-75048 30/07/25
*
*"constants declaration
*"BOC SA #SR-75048 12/08/25
*CONSTANTS : lc_ztcode       TYPE char5 VALUE 'CO11N',
*            lc_znbc1        TYPE char4 VALUE 'NBC1',
*            lc_znbf1        TYPE char4 VALUE 'NBF1',
*            lc_znbg1        TYPE char4 VALUE 'NBG1',
*            lc_znbg2        TYPE char4 VALUE 'NBG2',
*            lc_znbb1        TYPE char4 VALUE 'NBB1',
*            lc_zplant       TYPE char4 VALUE '3200',
*            lc_zfieldname_1 TYPE char15 VALUE 'AFRU-ZZSHIFT',
*            lc_zfieldname_2 TYPE char15 VALUE 'AFRU-ZZLINE',
*            lc_zscreen      TYPE char5 VALUE '0910',
*            lc_zline_1      TYPE char1 VALUE '1',
*            lc_zline_2      TYPE char1 VALUE '2',
*            lc_zline_3      TYPE char1 VALUE '3',
*            lc_zline_4      TYPE char1 VALUE '4',
*            lc_zline_5      TYPE char1 VALUE '5',
*            lc_zline_6      TYPE char1 VALUE '6',
*            lc_zline_7      TYPE char1 VALUE '7',
*            lc_zline_8      TYPE char1 VALUE '8',
*            lc_e            TYPE char1 VALUE 'E',
*            lc_i            TYPE char1 VALUE 'I'.
*"EOC SA #SR-75048 12/08/25
*IF sy-tcode = lc_ztcode.
*
*  DATA: lv_order_type TYPE aufk-auart,
*        lv_plant      TYPE aufk-werks.
*
*  lv_order_type = is_caufvd-auart. "Order type
*  lv_plant      = is_caufvd-werks. "Plant
*
*  IF lv_order_type = lc_znbc1   OR lv_order_type = lc_znbf1 OR lv_order_type = lc_znbg1
*    OR lv_order_type = lc_znbg2 OR lv_order_type = lc_znbb1 AND lv_plant = lc_zplant. "Conditional check
*
*    TYPES: BEGIN OF lty_corudynpfld,
*             zzfieldname TYPE fieldname,
*             zzscreen    TYPE sy-dynnr,
*             zzstepl     TYPE sy-stepl,
*           END OF lty_corudynpfld.
*
*    DATA: ls_dynp     TYPE lty_corudynpfld,
*          lt_dynpfld  TYPE TABLE OF lty_corudynpfld.
*
*    ls_dynp-zzfieldname = lc_zfieldname_1.
*    ls_dynp-zzscreen    = lc_zscreen.
*    ls_dynp-zzstepl     = 1.
*    APPEND ls_dynp TO lt_dynpfld.
*
*    ls_dynp-zzfieldname = lc_zfieldname_2.
*    ls_dynp-zzscreen    = lc_zscreen.
*    ls_dynp-zzstepl     = 1.
*    APPEND ls_dynp TO lt_dynpfld.
*
*    "BOC SA #SR-75048 31/07/25
*    "EOC SA #SR-75048 31/07/25
*
*    "BOC SA #SR-75048 04/08/25
*    IF afru-zzshift IS NOT INITIAL AND afru-zzline IS NOT INITIAL.
*
*      CASE lv_order_type.     "error message for validation according to order type
*
****BOC by Amit on 13-Jan-25 BA-2221
*        WHEN lc_znbc1.
*          IF afru-zzline = lc_zline_5 OR afru-zzline = lc_zline_6.
*          ELSE.
*            MESSAGE TEXT-001 TYPE lc_i DISPLAY LIKE lc_e.
*            SET CURSOR FIELD lc_zfieldname_2.
*          ENDIF.
*
*        WHEN lc_znbg1 .
*          IF afru-zzline = lc_zline_7.
*          ELSE.
*            MESSAGE TEXT-002 TYPE lc_i DISPLAY LIKE lc_e.
*            SET CURSOR FIELD lc_zfieldname_2.
*          ENDIF.
*
*        WHEN lc_znbg2 .
*          IF afru-zzline = lc_zline_8.
*          ELSE.
*            MESSAGE TEXT-004 TYPE lc_i DISPLAY LIKE lc_e.
*            SET CURSOR FIELD lc_zfieldname_2.
*          ENDIF.
*
*        WHEN lc_znbb1 .
*          IF afru-zzline = lc_zline_4.
*          ELSE.
*            MESSAGE TEXT-006 TYPE lc_i DISPLAY LIKE lc_e.
*            SET CURSOR FIELD lc_zfieldname_2.
*          ENDIF.
*
*        WHEN lc_znbf1 .
*          IF afru-zzline = lc_zline_1 OR afru-zzline = lc_zline_2 OR afru-zzline = lc_zline_3.
*          ELSE.
*            MESSAGE TEXT-007 TYPE lc_i DISPLAY LIKE lc_e.
*            SET CURSOR FIELD lc_zfieldname_2.
*          ENDIF.
*
*      ENDCASE.
*    ENDIF.
*    "EOC SA #SR-75048 04/08/25
*  ELSE.
*
*    CLEAR lt_dynpfld.
*
*  ENDIF.
*ENDIF.
*"EOC SA #SR-75048 30/07/25
***EOC--UJWAL--02.12.2026 BA-5396
