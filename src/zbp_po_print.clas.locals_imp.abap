CLASS lsc_zi_po_print DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.

CLASS lsc_zi_po_print IMPLEMENTATION.
  METHOD save_modified.
    IF zcl_po_pdf_util=>gt_buffer IS NOT INITIAL.
      MODIFY zdb_po_pdf FROM TABLE @zcl_po_pdf_util=>gt_buffer.
      CLEAR zcl_po_pdf_util=>gt_buffer.
    ENDIF.
  ENDMETHOD.
ENDCLASS.


CLASS lhc_POPrint DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR POPrint RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR POPrint RESULT result.

    METHODS GeneratePrint FOR MODIFY
      IMPORTING keys FOR ACTION POPrint~GeneratePrint RESULT result.
ENDCLASS.

CLASS lhc_POPrint IMPLEMENTATION.

  METHOD get_global_authorizations.
    IF requested_authorizations-%update = if_abap_behv=>mk-on.
      result-%update = if_abap_behv=>auth-allowed.
    ENDIF.
    IF requested_authorizations-%action-GeneratePrint = if_abap_behv=>mk-on.
      result-%action-GeneratePrint = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.


  METHOD get_instance_features.
    CHECK keys IS NOT INITIAL.

    DATA(lv_special) = zcl_po_pdf_util=>is_special_user( ).

    SELECT ebeln FROM zdb_po_pdf
      FOR ALL ENTRIES IN @keys
      WHERE ebeln = @keys-PurchaseOrder
      INTO TABLE @DATA(lt_done).

    result = VALUE #(
      FOR k IN keys
      ( %tky = k-%tky
        %action-GeneratePrint =
          COND #( WHEN lv_special = abap_false
                   AND line_exists( lt_done[ ebeln = k-PurchaseOrder ] )
                  THEN if_abap_behv=>fc-o-disabled
                  ELSE if_abap_behv=>fc-o-enabled ) ) ).
  ENDMETHOD.


  METHOD GeneratePrint.
    CHECK keys IS NOT INITIAL.

    DATA lt_upd TYPE TABLE FOR UPDATE zi_po_print\\POPrint.
    DATA lv_ts  TYPE timestampl.

    DATA(lv_special) = zcl_po_pdf_util=>is_special_user( ).
    DATA(lv_user)    = cl_abap_context_info=>get_user_technical_name( ).

    READ ENTITIES OF zi_po_print IN LOCAL MODE
      ENTITY POPrint
        FIELDS ( PurchaseOrderType )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    CHECK lt_docs IS NOT INITIAL.

    SELECT ebeln FROM zdb_po_pdf
      FOR ALL ENTRIES IN @lt_docs
      WHERE ebeln = @lt_docs-PurchaseOrder
      INTO TABLE @DATA(lt_done).

    LOOP AT lt_docs ASSIGNING FIELD-SYMBOL(<d>).

      " Normal user + already generated -> keep the stored copy
      IF lv_special = abap_false
         AND line_exists( lt_done[ ebeln = <d>-PurchaseOrder ] ).
        APPEND VALUE #( %tky = <d>-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-information
                                 text     = |PO { <d>-PurchaseOrder } was already generated| ) )
          TO reported-poprint.
        CONTINUE.
      ENDIF.

      zcl_po_pdf_util=>get_pdf(
        EXPORTING im_po    = <d>-PurchaseOrder
        IMPORTING ev_error = DATA(lv_err)
                  ev_pdf   = DATA(lv_pdf) ).

      IF lv_err IS NOT INITIAL OR lv_pdf IS INITIAL.
        APPEND VALUE #( %tky = <d>-%tky ) TO failed-poprint.
        APPEND VALUE #( %tky = <d>-%tky
                        %msg = new_message_with_text(
                                 severity = if_abap_behv_message=>severity-error
                                 text     = COND #( WHEN lv_err IS NOT INITIAL
                                                    THEN lv_err
                                                    ELSE |PDF for { <d>-PurchaseOrder } is empty| ) ) )
          TO reported-poprint.
        CONTINUE.
      ENDIF.

      GET TIME STAMP FIELD lv_ts.
      APPEND VALUE #( ebeln      = <d>-PurchaseOrder
                      pdf_data   = lv_pdf
                      created_by = lv_user
                      created_at = lv_ts ) TO zcl_po_pdf_util=>gt_buffer.

      " Touch the instance so the RAP framework runs save_modified
      APPEND VALUE #( %tky = <d>-%tky
                      PurchaseOrderType = <d>-PurchaseOrderType
                      %control-PurchaseOrderType = if_abap_behv=>mk-on ) TO lt_upd.
    ENDLOOP.

    IF lt_upd IS NOT INITIAL.
      MODIFY ENTITIES OF zi_po_print IN LOCAL MODE
        ENTITY POPrint
          UPDATE FROM lt_upd.
    ENDIF.

    READ ENTITIES OF zi_po_print IN LOCAL MODE
      ENTITY POPrint
        ALL FIELDS
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_res).

    result = VALUE #( FOR r IN lt_res ( %tky = r-%tky %param = r ) ).
  ENDMETHOD.

ENDCLASS.
