@EndUserText.label: 'PO FDP Items'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_PO_FDP_QUERY'
@ObjectModel.supportedCapabilities: [ #OUTPUT_FORM_DATA_PROVIDER ]
define custom entity ZI_PO_FDP_ITM 
{
  key PurchaseOrder   : ebeln;
  key PurchaseOrderItem : ebelp;
  
      SrNo            : abap.char(10);
      Item            : abap.char(50);
      Hsn             : abap.char(50);
      Description     : abap.string(0);
         ItemText        : abap.string(0);
      
      @Semantics.quantity.unitOfMeasure: 'Uom'
      Qty             : abap.quan(13,3);
      Uom             : abap.unit(3);
      
      @Semantics.amount.currencyCode: 'Currency'
      Price           : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      Amt             : abap.curr(15,2);


      @Semantics.amount.currencyCode: 'Currency'
      CgstAmt         : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      SgstAmt         : abap.curr(15,2);
      @Semantics.amount.currencyCode: 'Currency'
      IgstAmt         : abap.curr(15,2);
      
      DelDate : abap.dats;

      Currency        : abap.cuky;

      _Header         : association to parent ZI_PO_FDP_HDR on $projection.PurchaseOrder = _Header.PurchaseOrder;
}
