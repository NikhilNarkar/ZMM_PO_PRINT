@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value Help: PO Types'
define view entity ZI_PO_TYPE_VH
  as select distinct from ZI_PO_PRINT as PO

  left outer join I_PurchasingDocumentTypeText as TypeText
    on  TypeText.PurchasingDocumentType     = PO.PurchaseOrderType
    and TypeText.PurchasingDocumentCategory = 'F'
    and TypeText.Language                   = $session.system_language
{
      @EndUserText.label: 'PO Type'
  key PO.PurchaseOrderType,

      @EndUserText.label: 'Description'
      TypeText.PurchasingDocumentTypeName
}
