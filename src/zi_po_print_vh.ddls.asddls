@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value Help: Purchase Orders'
@Search.searchable: true
define view entity ZI_PO_PRINT_VH
  as select from ZI_PO_PRINT
{
      @EndUserText.label: 'Purchase Order'
      @Search.defaultSearchElement: true
  key PurchaseOrder,

      @EndUserText.label: 'PO Type'
      PurchaseOrderType,

      @EndUserText.label: 'PO Date'
      PurchaseOrderDate,

      @EndUserText.label: 'Vendor'
      Supplier,

      @EndUserText.label: 'Vendor Name'
      @Search.defaultSearchElement: true
      SupplierName
}
