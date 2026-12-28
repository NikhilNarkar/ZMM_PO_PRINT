*CLASS zcl_po_print_ve DEFINITION PUBLIC FINAL CREATE PUBLIC.
*  PUBLIC SECTION.
*    INTERFACES if_sadl_exit_calc_element_read .
*  PRIVATE SECTION.
*    METHODS get_pdf
*      IMPORTING iv_po TYPE ebeln
*      EXPORTING ev_error TYPE string ev_pdf TYPE xstring.
*ENDCLASS.
*
*
*
*CLASS ZCL_PO_PRINT_VE IMPLEMENTATION.
*
*
*  METHOD if_sadl_exit_calc_element_read~get_calculation_info.
*    INSERT `PURCHASEORDER` INTO TABLE et_requested_orig_elements.
*  ENDMETHOD.
*
*
*  METHOD if_sadl_exit_calc_element_read~calculate.
*    DATA lt_data TYPE STANDARD TABLE OF zc_po_print WITH DEFAULT KEY.
*    lt_data = CORRESPONDING #( it_original_data ).
*
*    LOOP AT lt_data ASSIGNING FIELD-SYMBOL(<fs>).
*      " Fast UI Load
*      <fs>-FileName  = |PurchaseOrder_{ <fs>-PurchaseOrder }.pdf|.
*      <fs>-MimeType  = 'application/pdf'.
*
*      " Generate PDF only when clicked
*      IF line_exists( it_requested_calc_elements[ table_line = 'ATTACHMENT' ] ).
*        get_pdf( EXPORTING iv_po = <fs>-PurchaseOrder
*                 IMPORTING ev_error = DATA(lv_err) ev_pdf = DATA(lv_pdf) ).
*        <fs>-Attachment = lv_pdf.
*        IF lv_err IS NOT INITIAL. <fs>-FileName = lv_err. ENDIF.
*      ENDIF.
*    ENDLOOP.
*    ct_calculated_data = CORRESPONDING #( lt_data ).
*  ENDMETHOD.
*
*
*  METHOD get_pdf.
*    CLEAR: ev_pdf, ev_error.
*    TRY.
*        DATA(lo_fdp) = cl_fp_fdp_services=>get_instance( iv_service_definition = `ZSD_PO_FDP` iv_max_depth = 2 ).
*
*        DATA(lt_keys) = lo_fdp->get_keys( ).
*        ASSIGN lt_keys[ name = 'PURCHASEORDER' ] TO FIELD-SYMBOL(<k1>). <k1>-value = iv_po.
*
*        DATA(lv_xml) = lo_fdp->read_to_xml_v2( it_select = lt_keys ).
*
*        " Assuming your Adobe Form is named ZFORM_PO_PRINT
*        DATA(lo_reader) = cl_fp_form_reader=>create_form_reader( `ZFORM_PO_PRINT` ).
*        cl_fp_ads_util=>render_pdf( EXPORTING iv_xml_data = lv_xml iv_xdp_layout = lo_reader->get_layout( ) iv_locale = 'en_US'
*                                    IMPORTING ev_pdf = ev_pdf ).
*      CATCH cx_root INTO DATA(lx_err).
*        ev_error = lx_err->get_text( ).
*    ENDTRY.
*  ENDMETHOD.
*ENDCLASS.


CLASS zcl_po_print_ve DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_sadl_exit_calc_element_read.
ENDCLASS.



CLASS ZCL_PO_PRINT_VE IMPLEMENTATION.


  METHOD if_sadl_exit_calc_element_read~get_calculation_info.
    INSERT `PURCHASEORDER` INTO TABLE et_requested_orig_elements.
  ENDMETHOD.


  METHOD if_sadl_exit_calc_element_read~calculate.
    DATA lt_typed_data TYPE STANDARD TABLE OF zc_po_print.
    lt_typed_data = CORRESPONDING #( it_original_data ).
    CHECK lt_typed_data IS NOT INITIAL.

    DATA(lv_need_pdf) = xsdbool( line_exists( it_requested_calc_elements[ table_line = 'ATTACHMENT' ] ) ).

    " Which POs have a stored PDF? Keys only, cheap.
    SELECT ebeln FROM zdb_po_pdf
      FOR ALL ENTRIES IN @lt_typed_data
      WHERE ebeln = @lt_typed_data-PurchaseOrder
      INTO TABLE @DATA(lt_stored).

    " Load the PDF content only when the UI asks for it
    IF lv_need_pdf = abap_true AND lt_stored IS NOT INITIAL.
      SELECT ebeln, pdf_data FROM zdb_po_pdf
        FOR ALL ENTRIES IN @lt_typed_data
        WHERE ebeln = @lt_typed_data-PurchaseOrder
        INTO TABLE @DATA(lt_pdf).
    ENDIF.

    LOOP AT lt_typed_data ASSIGNING FIELD-SYMBOL(<ls_data>).

      IF NOT line_exists( lt_stored[ ebeln = <ls_data>-PurchaseOrder ] ).
        <ls_data>-PdfStatus = 'Not generated - use Generate Print'.
        CONTINUE.
      ENDIF.

      <ls_data>-FileName  = |PO_{ <ls_data>-PurchaseOrder }.pdf|.
      <ls_data>-MimeType  = 'application/pdf'.
      <ls_data>-PdfStatus = 'Click to view PDF'.

      IF lv_need_pdf = abap_true.
        READ TABLE lt_pdf ASSIGNING FIELD-SYMBOL(<ls_pdf>)
          WITH KEY ebeln = <ls_data>-PurchaseOrder.
        IF sy-subrc = 0.
          <ls_data>-Attachment = <ls_pdf>-pdf_data.
        ENDIF.
      ENDIF.
    ENDLOOP.

    " Move data back IN PLACE row by row (avoids ITAB_ILLEGAL_SORT_ORDER)
    LOOP AT ct_calculated_data ASSIGNING FIELD-SYMBOL(<fs_calc>).
      DATA(lv_index) = sy-tabix.
      READ TABLE lt_typed_data INTO DATA(ls_mod) INDEX lv_index.
      IF sy-subrc = 0.
        MOVE-CORRESPONDING ls_mod TO <fs_calc>.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
