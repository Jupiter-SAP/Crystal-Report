@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Data Definition for crystal report'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory: #S,
    dataClass: #MIXED
}
define view entity ZR_CRYSTAL_CDS
  as select from I_OperationalAcctgDocItem
{
       @Search.defaultSearchElement: true
       @UI.selectionField   : [{ position:1 }]
       @UI.lineItem   : [{ position:1, label:'AccountingDocument' }]
       //@Consumption.filter : { mandatory: true }
       //@Consumption.valueHelpDefinition: [{ entity: { name: 'zbukrs_werks_vh', element: 'plant' } }]
       //@EndUserText.label: 'Purchase Order'
  key  AccountingDocument,

       @Search.defaultSearchElement: true
       @UI.selectionField   : [{ position:2 }]
       @UI.lineItem   : [{ position:2, label:'Company Code' }]
       //@Consumption.filter : { mandatory: true }
       //@Consumption.valueHelpDefinition: [{ entity: { name: 'zbukrs_werks_vh', element: 'plant' } }]
       // @EndUserText.label: 'Company Code'
  key  CompanyCode,

       @Search.defaultSearchElement: true
       @UI.selectionField   : [{ position:3 }]
       @UI.lineItem   : [{ position:3, label:'Fiscal Year' }]

  key  FiscalYear,
//  key  AccountingDocumentItem,

       @Search.defaultSearchElement: true
       @UI.selectionField   : [{ position:4 }]
       @UI.lineItem   : [{ position:4, label:'AccountingDocumentType' }]
       AccountingDocumentType

}
group by AccountingDocument, CompanyCode, FiscalYear, AccountingDocumentType
