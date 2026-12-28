CLASS zcl_po_pdf_util DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    CLASS-DATA gt_buffer TYPE STANDARD TABLE OF zdb_po_pdf WITH DEFAULT KEY.

    CLASS-METHODS is_special_user
      RETURNING VALUE(rv_special) TYPE abap_boolean.

    CLASS-METHODS get_pdf
      IMPORTING im_po    TYPE zi_po_print-PurchaseOrder
      EXPORTING ev_error TYPE string
                ev_pdf   TYPE xstring.
ENDCLASS.



CLASS ZCL_PO_PDF_UTIL IMPLEMENTATION.


  METHOD is_special_user.
    DATA(lv_user) = cl_abap_context_info=>get_user_technical_name( ).
    SELECT SINGLE @abap_true FROM zdb_mm_po_usr
      WHERE uname = @lv_user
      INTO @DATA(lv_found).
    rv_special = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.


  METHOD get_pdf.
    DATA lv_step TYPE string.
    CLEAR: ev_error, ev_pdf.

    TRY.
        lv_step = 'FDP get_instance (ZSD_PO_FDP)'.
        DATA(lo_fdp) = cl_fp_fdp_services=>get_instance(
          iv_service_definition = `ZSD_PO_FDP`
          iv_max_depth          = 2 ).

        lv_step = 'Set Keys'.
        DATA(lt_keys) = lo_fdp->get_keys( ).
        ASSIGN lt_keys[ name = 'PURCHASEORDER' ] TO FIELD-SYMBOL(<ls_key>).
        IF sy-subrc <> 0.
          ASSIGN lt_keys[ 1 ] TO <ls_key>.
        ENDIF.
        <ls_key>-value = im_po.

        lv_step = 'FDP read_to_xml_v2'.
        DATA(lv_xml) = lo_fdp->read_to_xml_v2( it_select = lt_keys ).

        lv_step = 'ADS render_pdf (ZFORM_PO_PRINT)'.
        DATA(lo_reader)     = cl_fp_form_reader=>create_form_reader( `ZFORM_PO_PRINT` ).
        DATA(lv_xdp_layout) = lo_reader->get_layout( ).

        cl_fp_ads_util=>render_pdf(
          EXPORTING iv_xml_data   = lv_xml
                    iv_xdp_layout = lv_xdp_layout
                    iv_locale     = 'en_US'
          IMPORTING ev_pdf        = ev_pdf ).

      CATCH cx_root INTO DATA(lx_error).
        CLEAR ev_pdf.
        ev_error = |ERROR [{ lv_step }]: { lx_error->get_text( ) }|.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
