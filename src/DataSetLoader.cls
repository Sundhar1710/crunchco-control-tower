Include %occStatus

Class CrunchCo.Loader.DataSetLoader
{

/// Imports all 17 CSV files into their SC.Data classes.
ClassMethod LoadAll(directory As %String = "/tmp/dataset/") As %Integer
{
    if $EXTRACT(directory,*)'="/" set directory=directory_"/"

    set totalLoaded=0, totalFailed=0, fileErrors=0

    write !!,"======================================"
    write !,"       CRUNCHCO DATASET IMPORT"
    write !,"======================================",!

    // STEP 1: LOCATIONS (loaded first, others refer to them)
    do ..Import(directory_"locations.csv","SC.Data.Location",
        $LISTBUILD("ID","uid","Name","name","Type","type","Status","status",
                   "Street","street","City","city","State","stateProvince",
                   "Country","country","Zip","postalCode","Coordinates","coordinates"),
        .totalLoaded,.totalFailed,.fileErrors)

    // STEP 2: REFERENCE DATA
    do ..Import(directory_"carriers.csv","SC.Data.Carrier",
        $LISTBUILD("ID","uid","Name","name","Type","type","Status","status"),
        .totalLoaded,.totalFailed,.fileErrors)

    do ..Import(directory_"suppliers.csv","SC.Data.Supplier",
        $LISTBUILD("ID","uid","Name","name","Type","type","Status","status",
                   "PrimaryLocation","primaryLocationId"),
        .totalLoaded,.totalFailed,.fileErrors)

    do ..Import(directory_"products.csv","SC.Data.Product",
        $LISTBUILD("ID","uid","Name","name","Type","type","Brand","productBrand",
                   "Category","productCategory","Family","productFamily"),
        .totalLoaded,.totalFailed,.fileErrors)

    do ..Import(directory_"customers.csv","SC.Data.Customer",
        $LISTBUILD("ID","uid","Name","name","Type","type","Status","status",
                   "PrimaryLocation","primaryLocationId"),
        .totalLoaded,.totalFailed,.fileErrors)

    // STEP 3: PRODUCT STRUCTURE, DEMAND AND INVENTORY
    do ..Import(directory_"BOM.csv","SC.Data.BOM",
        $LISTBUILD("bomid","uid","ProductId","productId","ItemId","itemId",
                   "Parent Item Id","parentItemId","Quantity","quantity",
                   "Unit of Measure","unitOfMeasure","Is Alternate","isAlternate",
                   "SubstituteFor","substituteFor"),
        .totalLoaded,.totalFailed,.fileErrors)

    do ..Import(directory_"demandPlan.csv","SC.Data.DemandPlan",
        $LISTBUILD("ID","uid","Product","productId","Location","locationId",
                   "StartDate","startDate","PeriodLength","timeFrameDays",
                   "Quantity","quantity","QuantityUOM","quantityUom"),
        .totalLoaded,.totalFailed,.fileErrors)

    do ..Import(directory_"inventoryThresholds.csv","SC.Data.InventoryThreshold",
        $LISTBUILD("id","uid","LocationId","siteLocationId","ProductId","productId",
                   "UpperThreshold","quantityUpperThreshold",
                   "LowerThreshold","quantityLowerThreshold"),
        .totalLoaded,.totalFailed,.fileErrors)

    Do ..Import(directory_"productInventory.csv","SC.Data.ProductInventory",
       $LISTBUILD("id","uid","LocationId","siteLocationId","ProductId","productId",
               "LotNumber","lotNumber","Quantity","quantity","UoM","quantityUom",
               "ExpirationDate","expirationDate"),
        .totalLoaded,.totalFailed,.fileErrors)

    // STEP 4: ORDER HEADERS
    do ..Import(directory_"purchaseOrders.csv","SC.Data.PurchaseOrder",
        $LISTBUILD("ID","uid","SupplierId","supplierId","Status","orderStatus",
                   "PlacedDate","orderPlacedDate","ShipTo","shipToLocationId",
                   "OrderValue","orderValue","ValueCurrency","orderCurrency",
                   "RequestShipDate","requestedShipDate",
                   "RequestedDeliveryDate","requestedDeliveryDate"),
        .totalLoaded,.totalFailed,.fileErrors)

    do ..Import(directory_"salesOrders.csv","SC.Data.SalesOrder",
        $LISTBUILD("ID","uid","CustomerId","customerId","Status","orderStatus",
                   "Type","type","PlacedDate","orderPlacedDate",
                   "ShipTo","shipToLocationId","OrderValue","orderValue",
                   "ValueCurrency","orderCurrency","RequestShipDate","requestedShipDate",
                   "RequestedDeliveryDate","requestedDeliveryDate",
                   "CommittedShipDate","committedShipDate",
                   "CommittedDeliveryDate","committedDeliveryDate"),
        .totalLoaded,.totalFailed,.fileErrors)

    // STEP 5: ORDER LINES
    do ..Import(directory_"purchaseOrderLines.csv","SC.Data.PurchaseOrderLine",
        $LISTBUILD("ID","uid","OrderId","purchaseOrderId","lineNumber","lineNumber",
                   "ProductId","productId","Quantity","quantity","UoM","unitOfMeasure",
                   "Status","status","Value","value","Currency","valueCurrency"),
        .totalLoaded,.totalFailed,.fileErrors)

    do ..Import(directory_"salesOrderLines.csv","SC.Data.SalesOrderLine",
        $LISTBUILD("ID","uid","OrderId","salesOrderId","lineNumber","lineNumber",
                   "ProductId","productId","Quantity","quantity","UoM","unitOfMeasure",
                   "Status","status","Value","value","Currency","valueCurrency"),
        .totalLoaded,.totalFailed,.fileErrors)

    // STEP 6: SHIPMENT HEADERS
    do ..Import(directory_"supplyShipments.csv","SC.Data.SupplyShipment",
        $LISTBUILD("ID","uid","SupplierId","supplierId","Status","status",
                   "CarrierID","carrierId","OriginId","originLocationId",
                   "DestinationId","destinationLocationId","ShipDate","actualShipDate",
                   "ETA","estimatedTimeOfArrival","DeliveryDate","deliveredDateTime",
                   "RequestedDeliveryDate","requestedTimeOfArrival",
                   "CommittedDeliveryDate","committedTimeOfArrival",
                   "TransportMode","transportMode","LatestCoordinate","latestCoordinate"),
        .totalLoaded,.totalFailed,.fileErrors)

    do ..Import(directory_"salesShipments.csv","SC.Data.SalesShipment",
        $LISTBUILD("ID","uid","CustomerId","customerId","Status","status",
                   "CarrierID","carrierId","OriginId","originLocationId",
                   "DestinationId","destinationLocationId","ShipDate","actualShipDate",
                   "ETA","estimatedTimeOfArrival","DeliveryDate","deliveredDateTime",
                   "RequestedDeliveryDate","requestedTimeOfArrival",
                   "CommittedDeliveryDate","committedTimeOfArrival",
                   "TransportMode","transportMode","LatestCoordinate","latestCoordinate"),
        .totalLoaded,.totalFailed,.fileErrors)

    // STEP 7: SHIPMENT LINES
    do ..Import(directory_"supplyShipmentLines.csv","SC.Data.SupplyShipmentLine",
        $LISTBUILD("ID","uid","ShipmentId","supplyShipmentId","lineNumber","lineNumber",
                   "OrderLineId","purchaseOrderLineId","OrderId","purchaseOrderId",
                   "OrderLineNumber","purchaseOrderLineNumber","ProductId","productId",
                   "Quantity","quantityShipped","UoM","unitOfMeasure"),
        .totalLoaded,.totalFailed,.fileErrors)

    do ..Import(directory_"salesShipmentLines.csv","SC.Data.SalesShipmentLine",
        $LISTBUILD("ID","uid","ShipmentId","salesShipmentId","lineNumber","lineNumber",
                   "OrderLineId","salesOrderLineId","OrderId","salesOrderId",
                   "OrderLineNumber","salesOrderLineNumber","ProductId","productId",
                   "Quantity","quantityShipped","UoM","unitOfMeasure"),
        .totalLoaded,.totalFailed,.fileErrors)

    // SUMMARY
    write !!,"======================================"
    write !,"             SUMMARY"
    write !,"======================================"
    write !,"Records saved/updated: ",totalLoaded
    write !,"Records failed:        ",totalFailed
    write !,"Files with errors:     ",fileErrors,!

    if (totalFailed>0)||(fileErrors>0) {
        write !,"Import completed WITH ERRORS. Read the messages above.",!
        return 0
    }
    write !,"All 17 files imported successfully.",!
    return 1
}

/// Loads one file and adds its counts to the running totals.
ClassMethod Import(path As %String, className As %String, mapping As %String, ByRef totalLoaded As %Integer, ByRef totalFailed As %Integer, ByRef fileErrors As %Integer)
{
    set ok=..LoadFile(path,className,mapping,.loaded,.failed)
    set totalLoaded=totalLoaded+loaded
    set totalFailed=totalFailed+failed
    if ok'=1 set fileErrors=fileErrors+1
}

/// Reads one CSV file and saves its rows into a persistent class.
/// Returns 1 if the file was processed, 0 if the file could not be used.
/// Only the first 3 error messages per file are printed, to keep the log readable.
ClassMethod LoadFile(path As %String, className As %String, mapping As %String, ByRef loaded As %Integer, ByRef failed As %Integer) As %Integer
{
    set loaded=0
    set failed=0

    if '##class(%File).Exists(path) {
        write !,"ERROR: File not found: ",path
        return 0
    }

    set stream=##class(%Stream.FileCharacter).%New()
    set sc=stream.LinkToFile(path)
    if $$$ISERR(sc) {
        write !,"ERROR opening file: ",path," ",$SYSTEM.Status.GetErrorText(sc)
        return 0
    }

    if stream.AtEnd {
        write !,"WARNING: Empty file: ",path
        return 0
    }

    set headers=..ParseCSV(stream.ReadLine())

    // Check that every mapped CSV column exists
    set headerOK=1
    for i=1:2:$LISTLENGTH(mapping) {
        if ..HeaderIndex(headers,$LISTGET(mapping,i))=0 {
            write !,"ERROR: Missing CSV column '",$LISTGET(mapping,i),"' in ",path
            set headerOK=0
        }
    }
    if 'headerOK return 0

    write !,"Loading ",className," ..."
    set rowNumber=1

    while 'stream.AtEnd {
        set line=stream.ReadLine()
        set rowNumber=rowNumber+1
        if line="" continue

        set fields=..ParseCSV(line)
        set uid=..GetMappedValue(headers,fields,mapping,"uid")
        if uid="" {
            set failed=failed+1
            if failed<=3 write !,"Row ",rowNumber,": missing UID"
            continue
        }

        try {
            // Open the record if it already exists, otherwise create it
            set obj=$CLASSMETHOD(className,"uidIndexOpen",uid)
            if '$ISOBJECT(obj) set obj=$CLASSMETHOD(className,"%New")

            set rowOK=1
            for i=1:2:$LISTLENGTH(mapping) {
                set propertyName=$LISTGET(mapping,i+1)
                set value=$LISTGET(fields,..HeaderIndex(headers,$LISTGET(mapping,i)))

                // Blank CSV value: leave the property unchanged
                if value'="" {
                    set value=..ConvertValue(className,propertyName,value,.valid)
                    if 'valid {
                        set rowOK=0
                        if failed<3 write !,"Row ",rowNumber,": invalid value for ",propertyName
                    }
                    else {
                        set $PROPERTY(obj,propertyName)=value
                    }
                }
            }

            if rowOK {
                set sc=obj.%Save()
                if $$$ISERR(sc) {
                    set failed=failed+1
                    if failed<=3 write !,"SAVE ERROR row ",rowNumber,": ",$SYSTEM.Status.GetErrorText(sc)
                }
                else {
                    set loaded=loaded+1
                }
            }
            else {
                set failed=failed+1
            }
        }
        catch ex {
            set failed=failed+1
            if failed<=3 write !,"ERROR row ",rowNumber,": ",ex.DisplayString()
        }
        set obj=""
    }

    set stream=""
    write !,"  Saved/updated: ",loaded," | Failed: ",failed
    if failed>3 write !,"  (",failed-3," more errors not shown)"
    return 1
}

/// Splits one CSV line into a list. Commas inside quotes are kept.
ClassMethod ParseCSV(line As %String) As %String
{
    // Remove Windows carriage return and BOM
    set line=$TRANSLATE(line,$CHAR(13))
    set line=$REPLACE(line,$CHAR(65279),"")
    // Some files start with the three UTF-8 BOM bytes read as text
    set line=$REPLACE(line,$CHAR(239,187,191),"")

    set fields=""
    set field=""
    set quoted=0
    set pos=1

    while pos<=$LENGTH(line) {
        set ch=$EXTRACT(line,pos)

        if ch="""" {
            if quoted&&($EXTRACT(line,pos+1)="""") {
                set field=field_""""
                set pos=pos+2
            }
            else {
                set quoted='quoted
                set pos=pos+1
            }
        }
        elseif (ch=",")&&('quoted) {
            set fields=fields_$LISTBUILD($ZSTRIP(field,"<>W"))
            set field=""
            set pos=pos+1
        }
        else {
            set field=field_ch
            set pos=pos+1
        }
    }

    set fields=fields_$LISTBUILD($ZSTRIP(field,"<>W"))
    return fields
}

/// Position of a column in the header list (0 = not found).
ClassMethod HeaderIndex(headers As %String, columnName As %String) As %Integer
{
    for i=1:1:$LISTLENGTH(headers) {
        if $LISTGET(headers,i)=columnName return i
    }
    return 0
}

/// Finds a CSV value by its target property name.
ClassMethod GetMappedValue(headers As %String, fields As %String, mapping As %String, propertyName As %String) As %String
{
    for i=1:2:$LISTLENGTH(mapping) {
        if $LISTGET(mapping,i+1)=propertyName {
            set columnNumber=..HeaderIndex(headers,$LISTGET(mapping,i))
            if columnNumber>0 return $LISTGET(fields,columnNumber)
            return ""
        }
    }
    return ""
}

/// Converts boolean, number and date values before they are assigned.
ClassMethod ConvertValue(className As %String, propertyName As %String, value As %String, ByRef valid As %Boolean) As %String
{
    set valid=1

    // Boolean
    if propertyName="isAlternate" {
        set lower=$ZCONVERT(value,"L")
        if (lower="true")||(lower="yes")||(value="1") return 1
        if (lower="false")||(lower="no")||(value="0") return 0
        set valid=0
        return ""
    }

    // Numbers
    if $LISTFIND($LISTBUILD("quantity","timeFrameDays","quantityUpperThreshold","quantityLowerThreshold","orderValue","value","quantityShipped"),propertyName) {
        if '$ISVALIDNUM(value) {
            set valid=0
            return ""
        }
        return +value
    }

    // Dates and timestamps
    if $LISTFIND($LISTBUILD("startDate","expirationDate","orderPlacedDate","requestedShipDate","requestedDeliveryDate","committedShipDate","committedDeliveryDate","actualShipDate","estimatedTimeOfArrival","deliveredDateTime","requestedTimeOfArrival","committedTimeOfArrival"),propertyName) {
        // 2026-12-11T10:30:00Z  ->  2026-12-11 10:30:00
        if $FIND(value,"T") set value=$PIECE(value,"T",1)_" "_$PIECE(value,"T",2,*)
        if $EXTRACT(value,*)="Z" set value=$EXTRACT(value,1,*-1)

        // Use the property's own conversion method if it exists.
        // If it does not exist, keep the text and let %Save check it.
        set converted=""
        try {
            set converted=$CLASSMETHOD(className,propertyName_"OdbcToLogical",value)
        }
        catch ex {
            set converted=value
        }
        return converted
    }

    // Everything else stays as text
    return value
}

}