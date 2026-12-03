*----------------------------------------------------------------------*
***INCLUDE LZFG_PP_PROD_LINEI01.
*----------------------------------------------------------------------*
***BOC--UJWAL--03.12.2026 BA-5396
*&---------------------------------------------------------------------*
*&      Module  ZM_VALIDATE_ENTRY  INPUT      (ZTPP_PROD_LINE screen)
*&---------------------------------------------------------------------*
MODULE zm_validate_entry INPUT.
  PERFORM zf_validate_entry.
ENDMODULE.

*&---------------------------------------------------------------------*
*&      Module  ZM_VALIDATE_ADD_PRODLINE  INPUT  (ZTPP_ADD_PRODLINE screen)
*&---------------------------------------------------------------------*
MODULE zm_validate_add_prodline INPUT.
  PERFORM zf_validate_add_prodline.
ENDMODULE.
***EOC--UJWAL--03.12.2026 BA-5396
