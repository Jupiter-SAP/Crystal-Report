@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Value help cds for crystal report'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType:{
    serviceQuality: #X,
    sizeCategory: #S,
    dataClass: #MIXED
}
define view entity zi_supplier_vh as select from I_OperationalAcctgDocItem as a 
inner join I_Supplier as b on a.Supplier = b.Supplier
{
    key a.Supplier,
    b.SupplierFullName
   
} group by a.Supplier, b.SupplierFullName
