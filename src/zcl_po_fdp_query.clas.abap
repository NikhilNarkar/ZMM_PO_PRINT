CLASS zcl_po_fdp_query DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
ENDCLASS.



CLASS ZCL_PO_FDP_QUERY IMPLEMENTATION.


  METHOD if_rap_query_provider~select.
    DATA: lt_hdr TYPE STANDARD TABLE OF ZI_PO_FDP_HDR,
          lt_itm TYPE STANDARD TABLE OF ZI_PO_FDP_ITM,
          lt_tax TYPE STANDARD TABLE OF ZI_PO_FDP_TAX.

    DATA(lt_ranges) = io_request->get_filter( )->get_as_ranges( ).
    DATA(lv_po) = CONV ebeln( VALUE #( lt_ranges[ name = 'PURCHASEORDER' ]-range[ 1 ]-low OPTIONAL ) ).

    CONSTANTS lc_nl TYPE string VALUE cl_abap_char_utilities=>newline.
    DATA: ls_po TYPE i_purchaseorderapi01.

    SELECT SINGLE purchaseorder, purchaseorderdate, supplier, paymentterms, incotermsclassification,YY1_POCHANGECOUNT_PDH,  incotermstransferlocation, companycode, purchaseordertype
      FROM i_purchaseorderapi01 WHERE purchaseorder = @lv_po INTO CORRESPONDING FIELDS OF @ls_po.

    SELECT textobjecttype, plainlongtext FROM i_purchaseordernotetp_2
      WHERE purchaseorder = @lv_po AND language = @sy-langu AND textobjecttype IN ('F01','F02','F03','F04', 'F06','F07','F16','F24')
      INTO TABLE @DATA(lt_hdr_notes).

        DATA: lv_remark TYPE string, lv_amdt TYPE string, lv_afd TYPE string, lv_spmd TYPE string,
          lv_note TYPE string, lv_quo TYPE string, lv_tnc TYPE string,
          lv_payterm_note TYPE string, lv_ref TYPE string.
*    lv_note TYPE string, lv_quo TYPE string, lv_tnc TYPE string.

    lv_amdt = ls_po-YY1_POChangeCount_PDH.

    LOOP AT lt_hdr_notes INTO DATA(ls_notes).
      CASE ls_notes-textobjecttype.
              WHEN 'F07'. lv_payterm_note = ls_notes-plainlongtext.
        WHEN 'F02'. lv_ref          = ls_notes-plainlongtext.
        WHEN 'F01'. lv_remark = ls_notes-plainlongtext.
*WHEN 'F01'. lv_note = ls_notes-plainlongtext.
*        WHEN 'F02'. lv_amdt = ls_notes-plainlongtext.
*        WHEN 'F03'. lv_afd = ls_notes-plainlongtext.
WHEN 'F03'. lv_tnc  = ls_notes-plainlongtext.
        WHEN 'F06'. lv_spmd = ls_notes-plainlongtext.
        WHEN 'F16'. lv_quo = ls_notes-plainlongtext.
*        WHEN 'F24'. lv_tnc = ls_notes-plainlongtext.
      ENDCASE.
    ENDLOOP.

    DATA(lv_supl) = |{ ls_po-supplier ALPHA = OUT }|.
    DATA(lv_podate) = |{ ls_po-purchaseorderdate+6(2) }.{ ls_po-purchaseorderdate+4(2) }.{ ls_po-purchaseorderdate+0(4) }|.

    DATA: lv_sr TYPE i, lv_amount TYPE p DECIMALS 2, lv_total TYPE p DECIMALS 2, lv_discount TYPE p DECIMALS 2,
          lv_subtotal TYPE p DECIMALS 2, lv_frt_tax TYPE p DECIMALS 2, lv_pnf TYPE p DECIMALS 2, lv_pck TYPE p DECIMALS 2,
          lv_cour TYPE p DECIMALS 2, lv_cgst TYPE p DECIMALS 2, lv_sgst TYPE p DECIMALS 2, lv_igst TYPE p DECIMALS 2,
          lv_tcs TYPE p DECIMALS 2, lv_tax TYPE p DECIMALS 2, lv_tot_tax TYPE p DECIMALS 2, lv_roundoff TYPE p DECIMALS 2,
          lv_final_total TYPE p DECIMALS 2, lv_tcs_rt TYPE p DECIMALS 2.

    SELECT a~purchaseorderitem, a~material, a~plant, a~orderquantity, a~purchaseorderquantityunit, a~netpriceamount, a~documentcurrency,
           a~taxcode, a~purchaseorderitemtext, a~br_ncm, a~netamount, b~consumptiontaxctrlcode, c~productdescription, d~plainlongtext AS itemnote,
           e~conditionrateamount, e~conditionquantity, e~conditioncurrency, a~subcontractor, a~manualdeliveryaddressid, a~purgdocpricedate
      FROM i_purchaseorderitemapi01 AS a
      LEFT JOIN i_productplantbasic AS b ON b~product = a~material AND b~plant = a~plant
      LEFT JOIN i_productdescription AS c ON c~product = a~material AND c~language = @sy-langu
      LEFT JOIN i_purchaseorderitemnotetp_2 AS d ON d~purchaseorder = a~purchaseorder AND d~purchaseorderitem = a~purchaseorderitem AND d~language = @sy-langu AND d~textobjecttype = 'F01'
      LEFT JOIN i_purordpricingelementtp_2 AS e ON e~purchaseorder = a~purchaseorder AND e~purchaseorderitem = a~purchaseorderitem AND ( e~conditiontype = 'PMP0' OR e~conditiontype = 'PPR0' ) AND e~conditionrateamount IS NOT INITIAL
      WHERE a~purchaseorder = @lv_po AND ( a~purchasingdocumentdeletioncode IS INITIAL OR a~purchasingdocumentdeletioncode <> 'L' )
      INTO TABLE @DATA(lt_item).

    SORT lt_item BY purchaseorderitem.

        " Print currency: USD / GBP / EUR from the price condition, otherwise INR
    DATA lv_print_curr TYPE waers VALUE 'INR'.
    DATA(ls_cur_item) = VALUE #( lt_item[ 1 ] OPTIONAL ).
    IF ls_cur_item-conditioncurrency = 'USD'
    OR ls_cur_item-conditioncurrency = 'GBP'
    OR ls_cur_item-conditioncurrency = 'EUR'.
      lv_print_curr = ls_cur_item-conditioncurrency.
    ENDIF.

    IF lt_item IS NOT INITIAL.
      SELECT purchaseorderitem, conditiontype, conditionamount FROM i_purorditmpricingelementapi01 WHERE purchaseorder = @lv_po INTO TABLE @DATA(lt_pricing).
    ENDIF.

    IF ls_po-paymentterms IS NOT INITIAL.
      SELECT SINGLE paymenttermsname FROM i_paymenttermstext WHERE paymentterms = @ls_po-paymentterms AND language = @sy-langu INTO @DATA(lv_payterms_text).
    ENDIF.

    " Payment terms text from PO header note F07
    " (falls back to incoterms if no F07 note is maintained)
    DATA(lv_prc_bss) = COND string(
      WHEN lv_payterm_note IS NOT INITIAL THEN lv_payterm_note
      ELSE |{ ls_po-incotermsclassification } { ls_po-incotermstransferlocation }| ).
*    DATA(lv_prc_bss) =  |{ ls_po-incotermsclassification } { ls_po-incotermstransferlocation }|.
*    SELECT SINGLE taxnumber3 FROM i_supplier WHERE supplier = @ls_po-supplier INTO @DATA(lv_gst).
 SELECT SINGLE taxnumber3, suppliername FROM i_supplier WHERE supplier = @ls_po-supplier
      INTO (@DATA(lv_gst), @DATA(lv_party_full)).

    DATA: lv_addressid TYPE ad_addrnum, lv_bp TYPE i_plant-businessplace, lv_gstino TYPE string.
    DATA(ls_first_item) = VALUE #( lt_item[ 1 ] OPTIONAL ).

    IF sy-subrc = 0.
      SELECT SINGLE addressid, businessplace FROM i_plant WHERE plant = @ls_first_item-plant INTO (@lv_addressid, @lv_bp).
      SELECT SINGLE * FROM i_businessplace WHERE businessplace = @lv_bp INTO @DATA(lv_gstin).
      lv_gstino = lv_gstin-in_gstidentificationnumber.
    ENDIF.

    DATA: ls_address TYPE i_address_2.
    IF lv_addressid IS NOT INITIAL.
      SELECT SINGLE organizationname2, streetname, streetprefixname1, streetprefixname2, cityname, postalcode, region, country
        FROM i_address_2 WITH PRIVILEGED ACCESS WHERE addressid = @lv_addressid INTO CORRESPONDING FIELDS OF @ls_address.
    ENDIF.

    SELECT SINGLE regionname FROM i_regiontext WHERE country = @ls_address-country AND region = @ls_address-region AND language = @sy-langu INTO @DATA(lv_region_text).
    SELECT SINGLE countryname FROM i_countrytext WHERE country = @ls_address-country AND language = @sy-langu INTO @DATA(lv_country_text).
    SELECT SINGLE phoneareacodesubscribernumber FROM i_addressphonenumber_2 WITH PRIVILEGED ACCESS WHERE addressid = @lv_addressid INTO @DATA(lv_phone).
    SELECT SINGLE faxareacodesubscribernumber FROM i_addressfaxnumber_2 WITH PRIVILEGED ACCESS WHERE addressid = @lv_addressid INTO @DATA(lv_fax).

    DATA(lv_street) = |{ ls_address-streetname } { ls_address-streetprefixname1 } { ls_address-streetprefixname2 }|.
    DATA(lv_plant_address) = |{ ls_address-organizationname2 }\n{ lv_street }\n{ ls_address-cityname } - { ls_address-postalcode }, { lv_region_text }, { lv_country_text }|.
    CONDENSE lv_plant_address.

    " ====================================================================
    " VENDOR ADDRESS SPLITTING LOGIC
    " ====================================================================
    DATA lv_sup_addrid TYPE ad_addrnum.
    SELECT SINGLE addressid FROM i_supplier WHERE supplier = @ls_po-supplier INTO @lv_sup_addrid.

    DATA: ls_sup_address TYPE i_address_2, lv_vend_mobile TYPE string, lv_vend_email_addr TYPE string.
    IF lv_sup_addrid IS NOT INITIAL.
      SELECT SINGLE organizationname1, streetname, streetprefixname1, streetprefixname2, cityname, postalcode, region, country
        FROM i_address_2 WITH PRIVILEGED ACCESS WHERE addressid = @lv_sup_addrid INTO CORRESPONDING FIELDS OF @ls_sup_address.

      SELECT SINGLE phoneareacodesubscribernumber FROM i_addressphonenumber_2 WITH PRIVILEGED ACCESS WHERE addressid = @lv_sup_addrid INTO @lv_vend_mobile.
      SELECT SINGLE emailaddress FROM i_addressemailaddress_2 WITH PRIVILEGED ACCESS WHERE addressid = @lv_sup_addrid INTO @lv_vend_email_addr.
    ENDIF.

    SELECT SINGLE regionname FROM i_regiontext WHERE country = @ls_sup_address-country AND region = @ls_sup_address-region AND language = @sy-langu INTO @DATA(lv_sup_region_text).
    SELECT SINGLE countryname FROM i_countrytext WHERE country = @ls_sup_address-country AND language = @sy-langu INTO @DATA(lv_sup_country_text).

    DATA(lv_vend_name) = ls_sup_address-organizationname1.
    DATA(lv_vend_street) = |{ ls_sup_address-streetname } { ls_sup_address-streetprefixname1 } { ls_sup_address-streetprefixname2 }\n{ lv_sup_region_text }, { lv_sup_country_text }|.
    DATA(lv_vend_citypin) = |{ ls_sup_address-postalcode } / { ls_sup_address-cityname }|.
    DATA(lv_vend_gstin) = lv_gst.

    " Legacy combined string (kept for fallback)
    DATA(lv_sup_street) = |{ ls_sup_address-streetname }{ lc_nl }{ ls_sup_address-streetprefixname1 } { ls_sup_address-streetprefixname2 }|.
    DATA(lv_supplier_address) = |{ ls_sup_address-organizationname1 }\n{ lv_sup_street } |.
    CONDENSE lv_supplier_address.

    " ====================================================================
    " BILL-TO ADDRESS SPLIT (Using Plant Details)
    " ====================================================================
    SELECT SINGLE addressid, companycodename FROM i_companycode WHERE companycode = @ls_po-companycode INTO @DATA(lv_porg_addrid).
    DATA ls_porg_address TYPE i_address_2.
    SELECT SINGLE streetname, cityname, postalcode FROM i_address_2 WITH PRIVILEGED ACCESS WHERE addressid = @lv_porg_addrid-addressid INTO CORRESPONDING FIELDS OF @ls_porg_address.
    SELECT SINGLE phoneareacodesubscribernumber FROM i_addressphonenumber_2 WITH PRIVILEGED ACCESS WHERE addressid = @lv_porg_addrid-addressid INTO @DATA(lv_cc_phone).
    SELECT SINGLE faxareacodesubscribernumber FROM i_addressfaxnumber_2 WITH PRIVILEGED ACCESS WHERE addressid = @lv_porg_addrid-addressid INTO @DATA(lv_cc_fax).

    DATA(lv_billto_name) = ls_address-organizationname2.
    DATA(lv_billto_addr) = |{ lv_street }\n{ ls_address-cityname } - { ls_address-postalcode }\n{ lv_region_text }, { lv_country_text }|.

    DATA(lv_ftr_addr) = |{ ls_address-organizationname2 }, { ls_porg_address-streetname }, { ls_porg_address-cityname } - { ls_porg_address-postalcode }.|.
    DATA(lv_ftr_no) = |{ lv_cc_phone }, { lv_cc_fax }|.

    " ====================================================================
    " SHIP-TO DELIVERY ADDRESS
    " Priority: 1. Subcontractor  2. Manual delivery address  3. Plant
    " Full address incl. District (e.g. "Dist Raisen"), Region, Country
    " ====================================================================
    DATA: lv_del_addrid TYPE ad_addrnum,
          lv_del_name   TYPE string,
          lv_del_addr   TYPE string,
          lv_del_phone  TYPE string.

    " 1. Subcontractor (subcontracting PO)
    IF ls_first_item-subcontractor IS NOT INITIAL.
      SELECT SINGLE addressid FROM i_supplier
        WHERE supplier = @ls_first_item-subcontractor
        INTO @lv_del_addrid.
    ENDIF.

    " 2. Manual delivery address on the PO item
    IF lv_del_addrid IS INITIAL AND ls_first_item-manualdeliveryaddressid IS NOT INITIAL.
      lv_del_addrid = ls_first_item-manualdeliveryaddressid.
    ENDIF.

    " 3. Plant address
    IF lv_del_addrid IS INITIAL.
      SELECT SINGLE addressid FROM i_plant
        WHERE plant = @ls_first_item-plant
        INTO @lv_del_addrid.
    ENDIF.

    IF lv_del_addrid IS NOT INITIAL.
      SELECT SINGLE addresseefullname, housenumber, streetname,
                    streetprefixname1, streetprefixname2,
                    streetsuffixname1, streetsuffixname2,
                    districtname, cityname, postalcode, region, country
        FROM i_address_2 WITH PRIVILEGED ACCESS
        WHERE addressid = @lv_del_addrid
        INTO @DATA(ls_del).

      SELECT SINGLE regionname FROM i_regiontext
        WHERE country = @ls_del-country AND region = @ls_del-region AND language = @sy-langu
        INTO @DATA(lv_del_region).

      SELECT SINGLE countryname FROM i_countrytext
        WHERE country = @ls_del-country AND language = @sy-langu
        INTO @DATA(lv_del_country).

      SELECT SINGLE phoneareacodesubscribernumber FROM i_addressphonenumber_2 WITH PRIVILEGED ACCESS
        WHERE addressid = @lv_del_addrid
        INTO @lv_del_phone.

      " Line 1: house no., street, street 2..5   ->  1-8, New Industrial Area,
      DATA lt_l1 TYPE STANDARD TABLE OF string WITH EMPTY KEY.
      lt_l1 = VALUE #( ( CONV string( ls_del-housenumber ) )
                       ( CONV string( ls_del-streetname ) )
                       ( CONV string( ls_del-streetprefixname1 ) )
                       ( CONV string( ls_del-streetprefixname2 ) )
                       ( CONV string( ls_del-streetsuffixname1 ) )
                       ( CONV string( ls_del-streetsuffixname2 ) ) ).
      DELETE lt_l1 WHERE table_line IS INITIAL.
      DATA(lv_line1) = concat_lines_of( table = lt_l1 sep = `, ` ).
      IF lv_line1 IS NOT INITIAL.
        lv_line1 = |{ lv_line1 },|.
      ENDIF.

      " Line 2: city, district, state - PIN       ->  Mandideep, Dist Raisen, Madhya Pradesh - 462046
      DATA lt_l2 TYPE STANDARD TABLE OF string WITH EMPTY KEY.
      lt_l2 = VALUE #( ( CONV string( ls_del-cityname ) )
                       ( CONV string( ls_del-districtname ) )
                       ( CONV string( lv_del_region ) ) ).
      DELETE lt_l2 WHERE table_line IS INITIAL.
      DATA(lv_line2) = concat_lines_of( table = lt_l2 sep = `, ` ).
      IF ls_del-postalcode IS NOT INITIAL.
        lv_line2 = COND #( WHEN lv_line2 IS INITIAL THEN CONV string( ls_del-postalcode )
                           ELSE |{ lv_line2 } - { ls_del-postalcode }| ).
      ENDIF.

      " Line 3: country name                      ->  India
      DATA(lv_line3) = CONV string( lv_del_country ).

      DATA lt_lines TYPE STANDARD TABLE OF string WITH EMPTY KEY.
      lt_lines = VALUE #( ( lv_line1 ) ( lv_line2 ) ( lv_line3 ) ).
      DELETE lt_lines WHERE table_line IS INITIAL.

      lv_del_name = ls_del-addresseefullname.
      lv_del_addr = concat_lines_of( table = lt_lines sep = lc_nl ).
    ENDIF.

    DATA(lv_cosg) = |{ lv_del_name }\n{ lv_del_addr }|.

    " ====================================================================
    " SHIP-TO GSTIN
    " Subcontractor : address-dependent GSTIN (IN3) of the delivery address,
    "                 fallback to the supplier's BP-level GSTIN
    " Plant / manual delivery address : plant business place GSTIN
    " ====================================================================
    DATA lv_ship_gstin TYPE string.

    IF ls_first_item-subcontractor IS NOT INITIAL.
      SELECT SINGLE bptaxnumber FROM i_buspartaddrdepdnttaxnmbr
        WHERE businesspartner          = @ls_first_item-subcontractor
          AND businesspartneraddressid = @lv_del_addrid
          AND bptaxtype                = 'IN3'
        INTO @lv_ship_gstin.

      IF lv_ship_gstin IS INITIAL.
        SELECT SINGLE taxnumber3 FROM i_supplier
          WHERE supplier = @ls_first_item-subcontractor
          INTO @lv_ship_gstin.
      ENDIF.
    ELSE.
      lv_ship_gstin = lv_gstino.
    ENDIF.

    SELECT SINGLE * FROM zi_gst_jsdn_off WHERE plant = @ls_first_item-plant INTO @DATA(ls_off).

    DATA lv_po_name TYPE string.
    IF ls_po-purchaseordertype EQ 'SMPM'. lv_po_name = 'SERVICE / WORK ORDER'. ELSE. lv_po_name = 'PURCHASE ORDER'. ENDIF.

    TYPES: BEGIN OF ty_tax_summary,
             rate TYPE p LENGTH 10 DECIMALS 2, cgst TYPE p LENGTH 16 DECIMALS 2, sgst TYPE p LENGTH 16 DECIMALS 2, igst TYPE p LENGTH 16 DECIMALS 2,
           END OF ty_tax_summary.
    DATA: lt_tax_summary TYPE STANDARD TABLE OF ty_tax_summary, ls_tax_summary TYPE ty_tax_summary.

    " ====================================================================
    " MAP ITEMS & LINE ITEM TAXES
    " ====================================================================
    LOOP AT lt_item INTO DATA(ls_item).
      IF ls_item-conditionquantity IS NOT INITIAL. " Saftey check
        ls_item-conditionrateamount = ls_item-conditionrateamount / ls_item-conditionquantity.
      ENDIF.

      lv_sr += 1.
      CLEAR lv_amount.
      lv_amount = ls_item-orderquantity * ls_item-conditionrateamount.
      lv_total += lv_amount.


      DATA(lv_item_text) =  ls_item-itemnote .


      SELECT taxcode, conditionrateratio, conditionrateratiounit, vatconditiontype FROM i_taxcoderate WHERE taxcode = @ls_item-taxcode AND cndnrecordvalidityenddate >= @sy-datum INTO TABLE @DATA(lt_tax_item).
      DATA(lv_base_amt) = ls_item-netamount.

      DATA: lv_item_cgst TYPE p LENGTH 16 DECIMALS 2 VALUE 0,
            lv_item_sgst TYPE p LENGTH 16 DECIMALS 2 VALUE 0,
            lv_item_igst TYPE p LENGTH 16 DECIMALS 2 VALUE 0.

      LOOP AT lt_tax_item INTO DATA(ls_tax).
        DATA(lv_rate) = ls_tax-conditionrateratio.
        READ TABLE lt_tax_summary INTO ls_tax_summary WITH KEY rate = lv_rate.
        IF sy-subrc <> 0. CLEAR ls_tax_summary. ls_tax_summary-rate = lv_rate. APPEND ls_tax_summary TO lt_tax_summary. READ TABLE lt_tax_summary INTO ls_tax_summary WITH KEY rate = lv_rate. ENDIF.

        CASE ls_tax-vatconditiontype.
          WHEN 'JICG'.
            ls_tax_summary-cgst += lv_base_amt * lv_rate / 100.
            lv_item_cgst = lv_base_amt * lv_rate / 100.
          WHEN 'JISG'.
            ls_tax_summary-sgst += lv_base_amt * lv_rate / 100.
            lv_item_sgst = lv_base_amt * lv_rate / 100.
          WHEN 'JIIG'.
            ls_tax_summary-igst += lv_base_amt * lv_rate / 100.
            lv_item_igst = lv_base_amt * lv_rate / 100.
          WHEN 'JITC'.
            IF lv_tcs_rt IS INITIAL. lv_tcs_rt = lv_rate. ENDIF.
        ENDCASE.
        MODIFY lt_tax_summary FROM ls_tax_summary INDEX sy-tabix.
      ENDLOOP.

      LOOP AT lt_pricing INTO DATA(ls_pr) WHERE purchaseorderitem = ls_item-purchaseorderitem.
        CASE ls_pr-conditiontype.
          WHEN 'Z000'. lv_discount += ls_pr-conditionamount.
          WHEN 'ZGTO'. lv_roundoff += ls_pr-conditionamount.
          WHEN 'ZFR1'. lv_frt_tax  += ls_pr-conditionamount.
          WHEN 'ZPKP'. lv_pnf      += ls_pr-conditionamount.
          WHEN 'ZPCK'. lv_pck      += ls_pr-conditionamount.
          WHEN 'FVA1'. lv_cour     += ls_pr-conditionamount.
        ENDCASE.
      ENDLOOP.

      APPEND VALUE #(
        PurchaseOrder     = lv_po
        PurchaseOrderItem = ls_item-purchaseorderitem
        SrNo              = |{ lv_sr }|
        Item              = ls_item-material
        Hsn               = ls_item-br_ncm
        Description       = ls_item-purchaseorderitemtext
        ItemText          = lv_item_text
        Qty               = ls_item-orderquantity
        Uom               = ls_item-purchaseorderquantityunit
        Price             = ls_item-conditionrateamount
        Amt               = lv_amount
        CgstAmt           = lv_item_cgst
        SgstAmt           = lv_item_sgst
        IgstAmt           = lv_item_igst
        DelDate = ls_item-PurgDocPriceDate
        Currency          = 'INR'
      ) TO lt_itm.
    ENDLOOP.

    CLEAR: lv_cgst, lv_sgst, lv_igst.
    LOOP AT lt_tax_summary INTO ls_tax_summary.
      lv_cgst += ls_tax_summary-cgst. lv_sgst += ls_tax_summary-sgst. lv_igst += ls_tax_summary-igst.
    ENDLOOP.

    SORT lt_tax_summary BY rate.
    IF lv_igst > 0. CLEAR: lv_cgst, lv_sgst. ENDIF.

    lv_subtotal = lv_total - lv_discount.
    lv_tax = lv_cgst + lv_sgst + lv_igst.
    lv_tcs = ( lv_subtotal + lv_tax ) * lv_tcs_rt / 100.
    lv_tot_tax = lv_tax + lv_tcs.
    lv_final_total = lv_subtotal + lv_tot_tax + lv_roundoff + lv_frt_tax + lv_pck + lv_pnf + lv_cour.

*    DATA(lv_note) = VALUE string( ).
*    LOOP AT lt_item INTO DATA(ls_note) WHERE itemnote IS NOT INITIAL. lv_note = ls_note-itemnote. EXIT. ENDLOOP.
    REPLACE ALL OCCURRENCES OF '@' IN lv_note WITH cl_abap_char_utilities=>newline.
    REPLACE ALL OCCURRENCES OF '@' IN lv_tnc  WITH cl_abap_char_utilities=>newline.

    LOOP AT lt_tax_summary INTO ls_tax_summary.
      IF ls_tax_summary-cgst > 0. APPEND VALUE #( PurchaseOrder = lv_po TaxType = 'CGST' Rate = |{ ls_tax_summary-rate }% :| Amount = ls_tax_summary-cgst Currency = lv_print_curr ) TO lt_tax. ENDIF.
      IF ls_tax_summary-sgst > 0. APPEND VALUE #( PurchaseOrder = lv_po TaxType = 'SGST' Rate = |{ ls_tax_summary-rate }% :| Amount = ls_tax_summary-sgst Currency = lv_print_curr ) TO lt_tax. ENDIF.
      IF ls_tax_summary-igst > 0. APPEND VALUE #( PurchaseOrder = lv_po TaxType = 'IGST' Rate = |{ ls_tax_summary-rate }% :| Amount = ls_tax_summary-igst Currency = lv_print_curr ) TO lt_tax. ENDIF.
    ENDLOOP.

     " Barcode content: PO number|Party name
    " Party = supplier name cut to 40 characters, same value as Gate Entry field TRANS
    DATA lv_party TYPE c LENGTH 40.
    lv_party = lv_party_full.
    DATA(lv_barcode) = |{ lv_po }\|{ lv_party }|.

    CASE io_request->get_entity_id( ).
      WHEN 'ZI_PO_FDP_HDR'.
        APPEND VALUE #(
          PurchaseOrder = lv_po TelNo = lv_phone Fax = lv_fax SlsOrgAdd = lv_plant_address PoName = lv_po_name           PoType = ls_po-purchaseordertype
          PoDt = lv_podate Suppl = lv_supl QtnNo = lv_quo AmdtNo = lv_amdt SuppAdd = lv_supplier_address CosgAddr = lv_cosg
          ItmDtls = lv_note Total = lv_total Disct = lv_discount Subtot = lv_subtotal FinAmt = lv_final_total TotTax = lv_tot_tax
          Roff = lv_roundoff FrtTx = lv_frt_tax Pnf = lv_pnf Pck = lv_pck Tcs = lv_tcs TcsRt = |{ lv_tcs_rt }| Cour = lv_cour
          GstNo = ls_off-gstno Division = ls_off-division Ppob = ls_off-ppob Zones = ls_off-statezone Comm = ls_off-commissionerate
          ExcRng = ls_off-range Charge = ls_off-charge PayTerms = lv_payterms_text ShpMd = lv_spmd PrcBss = lv_prc_bss
          AgstFrm = lv_afd Rmks = lv_remark State = ls_address-cityname SlsOrgFtr = lv_ftr_addr FtrNo = lv_ftr_no Tnc = lv_tnc
          BillInco = ls_po-IncotermsClassification
          BillIncoLoc = ls_po-IncotermsTransferLocation
  Ref         = lv_ref
          BarcodeText = lv_barcode

          " === MAP NEW SPLIT ADDRESS FIELDS ===
          VendorCode    = lv_supl
          VendName      = lv_vend_name
          VendStreet    = lv_vend_street
          VendCityPin   = lv_vend_citypin
          VendGstin     = lv_vend_gstin
          VendMobile    = lv_vend_mobile
          VendEmail     = lv_vend_email_addr
          BillToName    = lv_billto_name
          BillToAddrStr = lv_billto_addr
          ShipToName    = lv_del_name
          ShipToAddrStr = lv_del_addr
          ShipGstin     = lv_ship_gstin

          Currency = lv_print_curr
        ) TO lt_hdr.

        " Prevent ITAB_ILLEGAL_SORT_ORDER dump!
        SORT lt_hdr BY PurchaseOrder.

        IF io_request->is_total_numb_of_rec_requested( ). io_response->set_total_number_of_records( 1 ). ENDIF.
        IF io_request->is_data_requested( ). io_response->set_data( lt_hdr ). ENDIF.

      WHEN 'ZI_PO_FDP_ITM'.
        IF io_request->is_total_numb_of_rec_requested( ). io_response->set_total_number_of_records( lines( lt_itm ) ). ENDIF.
        IF io_request->is_data_requested( ). io_response->set_data( lt_itm ). ENDIF.

      WHEN 'ZI_PO_FDP_TAX'.
        IF io_request->is_total_numb_of_rec_requested( ). io_response->set_total_number_of_records( lines( lt_tax ) ). ENDIF.
        IF io_request->is_data_requested( ). io_response->set_data( lt_tax ). ENDIF.
    ENDCASE.

  ENDMETHOD.
ENDCLASS.
