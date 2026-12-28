@EndUserText.label: 'Purchase Order UI'
@UI.headerInfo: { typeName: 'Purchase Order', typeNamePlural: 'Purchase Orders' }
define root view entity ZC_PO_PRINT
  provider contract transactional_query
  as projection on ZI_PO_PRINT
{
           @UI.selectionField: [{ position: 10 }]
      @UI.lineItem: [ { position: 10 },
                      { type: #FOR_ACTION, dataAction: 'GeneratePrint',
                        label: 'Generate Print', position: 5 } ]
      @EndUserText.label: 'Purchase Order'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_PO_PRINT_VH', element: 'PurchaseOrder' } }]
  key PurchaseOrder,

      @UI.selectionField: [{ position: 20 }]
      @UI.lineItem: [{ position: 20 }]
      @EndUserText.label: 'PO Type'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_PO_TYPE_VH', element: 'PurchaseOrderType' } }]
      PurchaseOrderType,

      @UI.selectionField: [{ position: 30 }]
      @UI.lineItem: [{ position: 30 }]
      @EndUserText.label: 'PO Date'
      @Consumption.filter: { selectionType: #INTERVAL, multipleSelections: false }
      PurchaseOrderDate,

      @UI.lineItem: [{ position: 40 }]
      CompanyCode,

      @UI.selectionField: [{ position: 40 }]
      @UI.lineItem: [{ position: 50, label: 'Vendor' }]
      @EndUserText.label: 'Vendor'
      @ObjectModel.text.element: [ 'SupplierName' ]
      @UI.textArrangement: #TEXT_FIRST
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Supplier_VH', element: 'Supplier' } }]
      Supplier,

      @UI.hidden: true
      SupplierName,

      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_PO_PRINT_VE'
      virtual FileName  : abap.char( 50 ),

      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_PO_PRINT_VE'
      @Semantics.mimeType: true
      virtual MimeType  : abap.char( 50 ),
            @UI.lineItem: [{ position: 55, label: 'PDF Status' }]
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_PO_PRINT_VE'
      virtual PdfStatus : abap.char( 255 ),

      @UI.lineItem: [{ position: 60, label: 'Preview PDF' }]
      @ObjectModel.virtualElementCalculatedBy: 'ABAP:ZCL_PO_PRINT_VE'
      @Semantics.largeObject: {
        mimeType: 'MimeType',
        fileName: 'FileName',
        contentDispositionPreference: #INLINE
      }
      virtual Attachment : abap.rawstring( 0 )
}
