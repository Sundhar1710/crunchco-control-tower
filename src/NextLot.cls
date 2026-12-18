Class CrunchCo.API.NextLot
{

/// basic settings
Parameter CONTENTTYPE = "application/json";

Parameter CHARSET = "utf-8";

/// A lot needs at least 3 weeks (21 days) to be shippable as per contest rule
Parameter MINDAYS = 21;

/// GET /next-expiring/{productId}?asOf=2026-12-11&locationId=LOC-WARE-001
/// Finds the next eligible lot for a product, or across all products
/// Empty productId means search all products.
ClassMethod GetNextExpiringLot(productId As %String = "") As %Status
{
    try {
        // 1. Get date and optional location from request
        set asOf=$GET(%request.Data("asOf",1),"")
        set locId=$GET(%request.Data("locationId",1),"")
        set asOf=$SELECT((asOf="")||(asOf="today"):$ZDATE($HOROLOG,3),1:asOf)

        set asOfDays=..DateToDays(asOf)
        return:asOfDays<0 ..Fail("400 Bad Request","bad_date","asOf must be a real and valid date like '2026-12-11'")

        set cutoff=$ZDATE(asOfDays+..#MINDAYS,3)

        // 2. Validate optional location
        if locId'="" {
            set locIdExist=..Run("SELECT TOP 1 siteLocationId FROM SC_Data.ProductInventory WHERE siteLocationId = ?",locId)
            return:'locIdExist.%Next() ..Fail("404 Not Found","unknown_location","No inventory location found with id "_locId)
        }

        // 3. Validate product only when Product ID was supplied
        if productId'="" {
            set productId=$ZCONVERT(productId,"U")
            set product=..Run("SELECT uid FROM SC_Data.Product WHERE uid = ?",productId)
            return:'product.%Next() ..Fail("404 Not Found","unknown_product","No product with id "_productId)
        }

        // 4. Search for the earliest eligible lot
        // When productId is empty, this searches across every product.
        set sql="SELECT TOP 1 pi.uid, pi.productId, p.name AS productName, "
        set sql=sql_"pi.lotNumber, pi.siteLocationId, pi.quantityUom, pi.expirationDate, "
        set sql=sql_"pi.quantity - COALESCE(pi.quantityReserved,0) AS available "
        set sql=sql_"FROM SC_Data.ProductInventory pi "
        set sql=sql_"JOIN SC_Data.Product p ON p.uid = pi.productId "
        set sql=sql_"WHERE pi.expirationDate >= ? "
        set sql=sql_"AND pi.quantity - COALESCE(pi.quantityReserved,0) > 0 "

        set args=1
        set args(1)=cutoff

        if productId'="" {
            set sql=sql_"AND pi.productId = ? "
            set args=args+1
            set args(args)=productId
        }

        if locId'="" {
            set sql=sql_"AND pi.siteLocationId = ? "
            set args=args+1
            set args(args)=locId
        }

        set sql=sql_"ORDER BY pi.expirationDate, pi.siteLocationId, pi.uid"

        set lots=..Run(sql,args...)

        if 'lots.%Next() {
            set message="No eligible inventory lot with "_..#MINDAYS_" or more days remaining was found."
            return ..Fail("404 Not Found","no_eligible_lot",message)
        }

        // 5. Get selected lot information
        set selectedProductId=lots.%Get("productId")
        set siteId=lots.%Get("siteLocationId")
        set expiry=$PIECE(lots.%Get("expirationDate")," ",1)

        set lot={}
        set lot.inventoryRecordId=lots.%Get("uid")
        set lot.lotNumber=lots.%Get("lotNumber")
        set lot.locationId=siteId
        set lot.availableQuantity=+lots.%Get("available")
        set lot.unit=lots.%Get("quantityUom")
        set lot.expirationDate=expiry
        set lot.daysUntilExpiry=..DateToDays(expiry)-asOfDays

        // 6. Calculate stock at the selected product and location
        set stock={}
        set stock.onHandUnits=..SumAvailable(selectedProductId,siteId,$ZDATE(asOfDays,3))
        set stock.shippableUnits=..SumAvailable(selectedProductId,siteId,cutoff)

        // 7. Read inventory thresholds
        set th=..Run("SELECT quantityLowerThreshold, quantityUpperThreshold FROM SC_Data.InventoryThreshold WHERE productId = ? AND siteLocationId = ?",selectedProductId,siteId)

        if th.%Next() {
            set stock.minimumThreshold=+th.%Get("quantityLowerThreshold")
            set stock.maximumThreshold=+th.%Get("quantityUpperThreshold")
            do ..Assess(stock,stock.shippableUnits)
        }
        else {
            set stock.status="THRESHOLD_NOT_CONFIGURED"
            set stock.message="No thresholds are configured for this product at this location."
            set stock.recommendation="Configure inventory thresholds."
        }

        // 8. Return result
        set result={}
        set result.productId=selectedProductId
        set result.productName=lots.%Get("productName")
        set result.minDaysToShip=..#MINDAYS
        set result.asOfDate=asOf
        set result.lot=lot
        set result.stock=stock

        write result.%ToJSON()
        return $$$OK
    }
    catch ex {
        return ..Fail("500 Internal Server Error","server_error",$SYSTEM.Status.GetErrorText(ex.AsStatus()))
    }
}

/// Fills status, message and recommendation from the stock level
ClassMethod Assess(stock As %DynamicObject, units As %Integer)
{
    set lower=stock.minimumThreshold,upper=stock.maximumThreshold
    Set stockStatus=$LISTBUILD("LOW_STOCK","OVERSTOCK","STOCK_NORMAL")
    Set stockMessage=$LISTBUILD("Shippable stock is below the minimum threshold.",
        "Shippable stock is above the maximum threshold.",
        "Shippable stock is within the recommended range.")
    Set recommendation=$LISTBUILD("Create or review a replenishment order.",
        "Review future purchase orders and avoid unnecessary replenishment.",
        "No immediate stock adjustment is required.")
    Set position=$SELECT(units<lower:1,units>upper:2,1:3)
    set stock.status=$LIST(stockStatus,position)
    set stock.message=$LIST(stockMessage,position)
    set stock.recommendation=$LIST(recommendation,position)
}

/// Available units (quantity minus reserved) at one location, expiring on or after fromDate
ClassMethod SumAvailable(productId As %String, siteId As %String, fromDate As %String) As %Integer
{
    set sql="SELECT COALESCE(SUM(quantity - COALESCE(quantityReserved,0)),0) AS total "
    set sql=sql_"FROM SC_Data.ProductInventory "
    set sql=sql_"WHERE productId = ? AND siteLocationId = ? AND expirationDate >= ? "
    set sql=sql_"AND quantity - COALESCE(quantityReserved,0) > 0"
    set rs=..Run(sql,productId,siteId,fromDate)
    do rs.%Next()
    return +rs.%Get("total")
}

/// Runs a query with ? placeholders. Dates go in and out as 2026-12-11.
ClassMethod Run(sql As %String, args...) As %SQL.StatementResult
{
    set stmt=##class(%SQL.Statement).%New()
    set stmt.%SelectMode=1
    $$$ThrowOnError(stmt.%Prepare(sql))
    set rs=stmt.%Execute(args...)
    if rs.%SQLCODE<0 {
        throw ##class(%Exception.SQL).CreateFromSQLCODE(rs.%SQLCODE,rs.%Message)
    }
    return rs
}

/// "2026-12-11" -> day number, or -1 if it is not a real date
ClassMethod DateToDays(text As %String) As %Integer
{
    if text'?4N1"-"2N1"-"2N { return -1 }
    try { return $ZDATEH(text,3) }
    catch { return -1 }
}

/// Sends a JSON error with an HTTP status
ClassMethod Fail(status As %String, code As %String, message As %String) As %Status
{
    set %response.Status=status
    set err={}
    set err.error=code
    set err.message=message
    write err.%ToJSON()
    return $$$OK
}

}
