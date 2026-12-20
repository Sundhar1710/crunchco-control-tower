Include %occStatus

Class CrunchCo.API.SupplierPerformance Extends CrunchCo.API.Helper
{

/// KPI that holds the supplier late-delivery numbers
Parameter RISKKPI = "SupplierLateDeliveryPercentage";

/// Late-delivery percentages: warning from 40, critical from 50
Parameter WARNAT = 40;

Parameter CRITICALAT = 50;

/// Target on-time percentage shown on the dashboard
Parameter TARGET = 90;

ClassMethod GetSupplierOnTimeDelivery() As %Status
{
    set sql="SELECT s.supplierId, COALESCE(sup.name, s.supplierId) AS supplierName, COUNT(*) AS totalShipments, "
    set sql=sql_"SUM(CASE WHEN s.deliveredDateTime IS NOT NULL AND s.deliveredDateTime <> '' THEN 1 ELSE 0 END) AS deliveredShipments, "
    set sql=sql_"SUM(CASE WHEN s.deliveredDateTime IS NOT NULL AND s.deliveredDateTime <> '' AND s.deliveredDateTime > s.committedTimeOfArrival THEN 1 ELSE 0 END) AS lateShipments "
    set sql=sql_"FROM SC_Data.SupplyShipment s LEFT JOIN SC_Data.Supplier sup ON s.supplierId = sup.uid "
    set sql=sql_"GROUP BY s.supplierId, sup.name"

    set stmt=##class(%SQL.Statement).%New()
    return:$$$ISERR(stmt.%Prepare(sql)) ..Fail("Unable to prepare shipment query")
    set rs=stmt.%Execute()
    if rs.%SQLCODE<0 {
        return ..Send({"success":0,"sqlCode":(rs.%SQLCODE),"sqlMessage":(rs.%Message)})
    }

    set suppliers=[], sumTotal=0, sumDelivered=0, sumLate=0
    while rs.%Next() {
        set id=rs.%Get("supplierId")
        set total=+rs.%Get("totalShipments"), delivered=+rs.%Get("deliveredShipments"), late=+rs.%Get("lateShipments")
        set percentage=0
        set:delivered>0 percentage=((delivered-late)/delivered)*100
        do suppliers.%Push({"supplierId":(id),"supplierName":(rs.%Get("supplierName")),"totalShipments":(total),"deliveredShipments":(delivered),"onTimeShipments":(delivered-late),"lateShipments":(late),"undeliveredShipments":(total-delivered),"onTimePercentage":(percentage)})
        set sumTotal=sumTotal+total, sumDelivered=sumDelivered+delivered, sumLate=sumLate+late
    }

    set overall=0
    set:sumDelivered>0 overall=((sumDelivered-sumLate)/sumDelivered)*100

    return ..Send({"success":1,"targetPercentage":(..#TARGET),"supplierCount":(suppliers.%Size()),"totalShipments":(sumTotal),"deliveredShipments":(sumDelivered),"onTimeShipments":(sumDelivered-sumLate),"lateShipments":(sumLate),"undeliveredShipments":(sumTotal-sumDelivered),"overallOnTimePercentage":(overall),"suppliers":(suppliers)})
}

ClassMethod GetSupplierLateDeliveryRisk() As %Status
{
    return:'..HasCredentials() ..Fail("SCO credentials are not configured")

    set status=..Call("GET","/api/SC/scbi/v1/kpi/values/"_..#RISKKPI_"?expandDimension=supplierid",,.text)

    return:status=0 ..Fail("Unable to retrieve supplier late-delivery KPI from SCO")
    return:status'=200 ..Fail("SCO late-delivery KPI request failed",status)

    write text
    return $$$OK
}

ClassMethod GetTotalRevenue() As %Status
{
    set status=..Call("GET","/api/SC/scbi/v1/kpi/values/TotalRevenue",,.text)
    return:status=0 ..Fail("Unable to connect to SCO Analytics API")
    return:status'=200 ..Fail("SCO Analytics API request failed",status)
    write text
    return $$$OK
}

/// Creates, closes or reopens one issue per supplier from the supplier late-delivery KPI.
ClassMethod ProcessSupplierLateDeliveryIssues() As %Status
{
    return:'..HasCredentials() ..Fail("SCO credentials are not configured")

    set today=$ZDATE($HOROLOG,3)
    set created=[], reopened=[], skipped=[], autoClosed=[], healthy=[], failed=[]

    // Supplier-level KPI values
    set status=..Call("GET","/api/SC/scbi/v1/kpi/values/"_..#RISKKPI_"?expandDimension=supplierid",,.text)
    return:status=0 ..Fail("Unable to retrieve supplier percentage KPI")
    return:status'=200 ..Fail("Supplier KPI request failed",status)
    set values={}.%FromJSON(text).%Get("values")
    return:'$ISOBJECT(values) ..Fail("KPI response does not contain supplier values")

    for i=0:1:values.%Size()-1 {
        set item=values.%Get(i)
        set supplierId=item.%Get("label")
        set details=item.%Get("details")
        set lateCount=+details.%Get("rawValue"), deliveredCount=+details.%Get("baseValue")
        continue:deliveredCount=0

        set percentage=(lateCount/deliveredCount)*100
        set isHealthy=(percentage<..#WARNAT)
        set riskLevel=$SELECT(percentage>=..#CRITICALAT:"Critical",1:"Warning")
        set issueUid="CRUNCHCO-LATE-SUP-"_supplierId
        set issuePath="/api/SC/scdata/v1/issues/"_issueUid
        set description=supplierId_" late-delivery percentage is "_$JUSTIFY(percentage,0,2)_"% ("_lateCount_" late shipments out of "_deliveredCount_" delivered shipments). Risk level: "_riskLevel_"."
        do:isHealthy healthy.%Push(supplierId)

        // Does the issue exist already?
        set status=..Call("GET",issuePath,,.text)
        if status=0 {
            do ..Problem(failed,supplierId,"Unable to check existing issue")
            continue
        }

        // No issue yet: create one for a risky supplier
        if status=404 {
            continue:isHealthy
            set issue={"uid":(issueUid),"description":(description),"issueCategory":"SupplierLateDeliveryRisk","triggerType":"API","triggerObjectId":(..#RISKKPI),"impactedObjectType":"Supplier","impactedObjectId":(supplierId),"severity":2,"urgency":2,"status":"open","source":"CrunchCo Control Tower"}
            set status=..Call("POST","/api/SC/scdata/v1/issues",issue,.response)
            if status=0 {
                do ..Problem(failed,supplierId,"Unable to send issue creation request")
            }
            elseif (status=200)||(status=201) {

                // Save ActionDate in CrunchCo metadata table
                set sc=##class(CrunchCo.Data.IssueMetadata).SaveDates(issueUid,today,"")

                // Record successful SCO issue creation
                do created.%Push({"supplierId":(supplierId),"issueUid":(issueUid),"percentage":(percentage),"riskLevel":(riskLevel),"actionDate":(today)})

                // Report metadata failure separately
                if $$$ISERR(sc) {
                    do ..Problem(failed,supplierId,"Issue created in SCO, but ActionDate metadata could not be saved")
                }
            }
            else {
                do ..Problem(failed,supplierId,"SCO issue creation failed: "_response,status)
            }

            continue
        }

        if status'=200 {
            do ..Problem(failed,supplierId,"Unexpected response checking existing issue",status)
            continue
        }
        set existing={}.%FromJSON(text)
        set existingStatus=existing.%Get("status")
        set existingActionDate=existing.%Get("actionDate")

        // Healthy supplier: close an open issue
        if isHealthy {
            continue:existingStatus'="open"
            set status=..Call("POST","/api/SC/scbi/v1/closeissue/"_issueUid,{})
            if status=0 {
                do ..Problem(failed,supplierId,"Automatic close request failed")
                continue
            }
            if (status'=200)&&(status'=204) {
                do ..Problem(failed,supplierId,"Unable to automatically close issue",status)
                continue
            }
            // Store the resolution time
            set resolvedTime=..Now()
            set status=..Call("PATCH",issuePath,{"resolvedDate":(resolvedTime)})
            if (status'=200)&&(status'=201)&&(status'=204) {
                do ..Problem(failed,supplierId,"Issue closed but resolvedDate update failed",status)
            }
            else {
                do autoClosed.%Push({"supplierId":(supplierId),"issueUid":(issueUid),"resolvedDate":(resolvedTime)})
            }
            continue
        }

        // Risky supplier, issue already open
        // Risky supplier, issue already open
        if existingStatus="open" {

            // Preserve the original issue creation timestamp as ActionDate
            set existingActionDate=existing.%Get("recordCreatedTime")

            // Populate or update the metadata record
            set sc=##class(CrunchCo.Data.IssueMetadata).SaveDates(issueUid,existingActionDate,"")

            if $$$ISERR(sc) {
                do ..Problem(failed,supplierId,"Existing issue found, but ActionDate metadata could not be saved")
            }

            do skipped.%Push({"supplierId":(supplierId),"issueUid":(issueUid),"percentage":(percentage),"riskLevel":(riskLevel)})

            continue
        }

        // Closed today: no second action today
        if $EXTRACT(existingActionDate,1,10)=today {
            do skipped.%Push({"supplierId":(supplierId),"issueUid":(issueUid),"reason":"Already closed today"})
            continue
        }

        // Reopen an older closed issue
        set update={"status":"open","actionDate":(today),"resolvedDate":"","description":(description),"severity":2,"urgency":2}
        set status=..Call("PATCH",issuePath,update)
        if status=0 {
            do ..Problem(failed,supplierId,"Unable to reopen previous issue")
        }
        elseif (status'=200)&&(status'=201)&&(status'=204) {
            do ..Problem(failed,supplierId,"SCO rejected issue reopening",status)
        }
        else {
            do reopened.%Push({"supplierId":(supplierId),"issueUid":(issueUid),"percentage":(percentage),"riskLevel":(riskLevel),"actionDate":(today)})
        }
    }

    return ..Send({"success":1,"date":(today),"kpiName":(..#RISKKPI),"warningThreshold":(..#WARNAT),"criticalThreshold":(..#CRITICALAT),"created":(created),"reopened":(reopened),"alreadyExists":(skipped),"autoClosed":(autoClosed),"healthySuppliers":(healthy),"failed":(failed)})
}

/// Adds a failed entry for one supplier to a list
ClassMethod Problem(list As %DynamicArray, supplierId As %String, error As %String, httpStatus As %String = "")
{
    set entry={"supplierId":(supplierId),"error":(error)}
    do:httpStatus'="" entry.%Set("httpStatus",httpStatus)
    do list.%Push(entry)
}

}
