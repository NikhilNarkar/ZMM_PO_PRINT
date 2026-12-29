@EndUserText.label: 'PO FDP Header'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_PO_FDP_QUERY'
@ObjectModel.supportedCapabilities: [ #OUTPUT_FORM_DATA_PROVIDER ]
define root custom entity ZI_PO_FDP_HDR 
{
  key PurchaseOrder   : ebeln;
      TelNo           : abap.char(50);
      Fax             : abap.char(50);
      SlsOrgAdd       : abap.char(255);
      PoName          : abap.char(50);
       PoType          : abap.char(4);
      PoDt            : abap.char(20);
      Suppl           : abap.char(50);
      QtnNo           : abap.char(100);
      AmdtNo          : abap.char(100);
      SuppAdd         : abap.char(255);
      CosgAddr        : abap.char(255);
      ItmDtls         : abap.string(0);
      ShipGstin : abap.char(18);
      @Semantics.amount.currencyCode: 'Currency'
      Total           : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      Disct           : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      Subtot          : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      FinAmt          : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      TotTax          : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      Roff            : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      FrtTx           : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      Pnf             : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      Pck             : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      Tcs             : abap.curr(15,2);
      TcsRt           : abap.char(10);
      @Semantics.amount.currencyCode: 'Currency'
      Cour            : abap.curr(15,2);
      
      GstNo           : abap.char(50);
      Division        : abap.char(50);
      Ppob            : abap.char(255);
      Zones            : abap.char(50);
      Comm            : abap.char(50);
      ExcRng          : abap.char(50);
      Charge          : abap.char(50);
      PayTerms        : abap.char(100);
      ShpMd           : abap.char(100);
      PrcBss          : abap.char(100);
      AgstFrm         : abap.char(100);
      Rmks            : abap.string(0);
      State           : abap.char(100);
      SlsOrgFtr       : abap.char(255);
      FtrNo           : abap.char(100);
      Tnc             : abap.string(0);
      VendorCode : abap.char( 10 );
      ItemDetails : abap.char( 100 );
        Ref         : abap.char( 255 );


      VendName        : abap.char(100);
      VendStreet      : abap.char(255);
      VendCityPin     : abap.char(100);
      VendGstin       : abap.char(50);
      VendMobile      : abap.char(50);
      VendEmail       : abap.char(100);
      
      BillToName      : abap.char(100);
      BillToAddrStr   : abap.char(255);
      
      ShipToName      : abap.char(100);
      ShipToAddrStr   : abap.char(255);
      BillInco : abap.char( 3 );
      BillIncoLoc : abap.char( 28 );
      // QR code content: <PO number>|<party name>  (scanned in Gate Entry)
      BarcodeText : abap.char( 60 );
      

      Currency        : abap.cuky;

      _Items          : composition [0..*] of ZI_PO_FDP_ITM;
      _Taxes          : composition [0..*] of ZI_PO_FDP_TAX;
}
