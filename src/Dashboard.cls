Class CrunchCo.API.Dashboard
{

/// GET warehouse humidity records
ClassMethod GetHumidity() As %Status
{
    try {
        set sql = "SELECT uid, humidity, humiditystatus, observationtime, "
        set sql = sql_"precipitation, temperature, warehousename, "
        set sql = sql_"recordCreatedTime, lastUpdatedTime "
        set sql = sql_"FROM SC_Data.WarehouseHumidity ORDER BY ID"

        set stmt = ##class(%SQL.Statement).%New()
        set sc = stmt.%Prepare(sql)
        throw:$$$ISERR(sc) ##class(%Exception.StatusException).CreateFromStatus(sc)
        set rs = stmt.%Execute()

        set data = ##class(%DynamicArray).%New()
        while rs.%Next() {
            set item = ##class(%DynamicObject).%New()
            set item.uid = rs.%Get("uid")
            set item.humidity = +rs.%Get("humidity")
            set item.humiditystatus = rs.%Get("humiditystatus")
            set item.observationtime = rs.%Get("observationtime")
            set item.precipitation = +rs.%Get("precipitation")
            set item.temperature = +rs.%Get("temperature")
            set item.warehousename = rs.%Get("warehousename")
            set item.recordCreatedTime = rs.%Get("recordCreatedTime")
            set item.lastUpdatedTime = rs.%Get("lastUpdatedTime")
            do data.%Push(item)
        }
        write data.%ToJSON()
        return $$$OK
    }
    catch ex {
        set %response.Status = "500 Internal Server Error"
        set err = ##class(%DynamicObject).%New()
        set err.error = "humidity_error"
        set err.message = ex.DisplayString()
        write err.%ToJSON()
        return $$$OK
    }
}

/// GET open SCO issues
/// GET open SCO issues with CrunchCo metadata dates.
ClassMethod GetIssues() As %Status
{
    Try {
        Set sql = "SELECT "
        Set sql = sql_"i.ID, i.uid, i.description, "
        Set sql = sql_"i.impactedObjectId, i.impactedObjectType, "
        Set sql = sql_"i.severity, i.status, "
        Set sql = sql_"i.triggerObjectId, i.triggerType, "

        // Prefer our stored action date.
        // Fall back to SCO's original creation timestamp.
        Set sql = sql_"COALESCE(NULLIF(m.ActionDate,''), "
        Set sql = sql_"CAST(i.recordCreatedTime AS VARCHAR(50))) AS actionDate, "

        Set sql = sql_"m.ResolvedDate AS resolvedDate, "
        Set sql = sql_"i.recordCreatedTime, "
        Set sql = sql_"i.lastUpdatedTime "

        Set sql = sql_"FROM SC_Data.Issue i "

        Set sql = sql_"LEFT JOIN CrunchCo_Data.IssueMetadata m "
        Set sql = sql_"ON i.uid = m.IssueUID "

        Set sql = sql_"WHERE LOWER(i.status) = 'open' "
        Set sql = sql_"ORDER BY i.ID DESC"

        Set stmt = ##class(%SQL.Statement).%New()
        Set sc = stmt.%Prepare(sql)

        Throw:$$$ISERR(sc) ##class(%Exception.StatusException).CreateFromStatus(sc)

        Set rs = stmt.%Execute()

        Set data = ##class(%DynamicArray).%New()

        While rs.%Next() {
            Set item = ##class(%DynamicObject).%New()

            Set item.ID = rs.%Get("ID")
            Set item.uid = rs.%Get("uid")
            Set item.description = rs.%Get("description")
            Set item.impactedObjectId = rs.%Get("impactedObjectId")
            Set item.impactedObjectType = rs.%Get("impactedObjectType")
            Set item.severity = rs.%Get("severity")
            Set item.status = rs.%Get("status")
            Set item.triggerObjectId = rs.%Get("triggerObjectId")
            Set item.triggerType = rs.%Get("triggerType")

            Set item.actionDate = rs.%Get("actionDate")
            Set item.resolvedDate = rs.%Get("resolvedDate")

            Set item.recordCreatedTime = rs.%Get("recordCreatedTime")
            Set item.lastUpdatedTime = rs.%Get("lastUpdatedTime")

            Do data.%Push(item)
        }

        Write data.%ToJSON()
        Return $$$OK
    }
    Catch ex {
        Set %response.Status = "500 Internal Server Error"

        Set err = ##class(%DynamicObject).%New()
        Set err.error = "issues_error"
        Set err.message = ex.DisplayString()

        Write err.%ToJSON()
        Return $$$OK
    }
}

}
