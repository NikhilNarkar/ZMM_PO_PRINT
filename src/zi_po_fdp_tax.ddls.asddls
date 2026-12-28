@EndUserText.label: 'PO FDP Taxes'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_PO_FDP_QUERY'
@ObjectModel.supportedCapabilities: [ #OUTPUT_FORM_DATA_PROVIDER ]
define custom entity ZI_PO_FDP_TAX 
{
  key PurchaseOrder   : ebeln;
  key TaxType         : abap.char(10); 
  
      Rate            : abap.char(20);
      @Semantics.amount.currencyCode: 'Currency'
      Amount          : abap.curr(15,2);
      Currency        : abap.cuky;

      _Header         : association to parent ZI_PO_FDP_HDR on $projection.PurchaseOrder = _Header.PurchaseOrder;
}
