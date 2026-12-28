@EndUserText.label: 'Purchase Order Print Interface'
define root view entity ZI_PO_PRINT
  as select from I_PurchaseOrderAPI01 as PO

  left outer join I_Supplier as Supp
    on PO.Supplier = Supp.Supplier
{
  key PO.PurchaseOrder,
      PO.PurchaseOrderType,
      PO.CompanyCode,
      PO.PurchaseOrderDate,
      PO.Supplier,
      Supp.SupplierName
}
