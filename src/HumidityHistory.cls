Include %occStatus

Class CrunchCo.API.HumidityHistory
{

ClassMethod GetHistory(warehouseUid As %String = "LOC-WARE-001") As %Status
{
    Set statement = ##class(%SQL.Statement).%New()
    Set sql = "SELECT ObservationTime, Humidity, Temperature "_
              "FROM CrunchCo_Humidity.WeatherHistory "_
              "WHERE WarehouseUid = ? "_
              "ORDER BY ObservationTime ASC"
    Set sc = statement.%Prepare(sql)
    If $$$ISERR(sc) {
        Write "{""success"":false,""error"":""Unable to prepare humidity history query""}"
        Quit $$$OK
    }
    Set rows = statement.%Execute(warehouseUid)

    Set observations = ##class(%DynamicArray).%New()
    While rows.%Next() {
        Set item = ##class(%DynamicObject).%New()
        Do item.%Set("observationTime", rows.%Get("ObservationTime"))
        Do item.%Set("humidity", rows.%Get("Humidity"))
        Do item.%Set("temperature", rows.%Get("Temperature"))
        Do observations.%Push(item)
    }

    Set response = ##class(%DynamicObject).%New()
    Do response.%Set("success", 1)
    Do response.%Set("warehouseUid", warehouseUid)
    Do response.%Set("periodDays", 14)
    Do response.%Set("count", observations.%Size())
    Do response.%Set("observations", observations)
    Write response.%ToJSON()
    Quit $$$OK
}

}
