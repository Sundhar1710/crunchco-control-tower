Class CrunchCo.Humidity.WarehouseAPIProcess Extends Ens.BusinessProcess
{

Method OnRequest(pRequest As CrunchCo.Humidity.WarehouseRequest, Output pResponse As Ens.Response) As %Status
{

    // Does this warehouse already have history rows?
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT TOP 1 1 FROM CrunchCo_Humidity.WeatherHistory WHERE warehouseUid = ?",pRequest.WarehouseUid)
    quit:rs.%SQLCODE<0 $$$ERROR($$$GeneralError,"History check failed: "_rs.%Message)
    set hasHistory=rs.%Next()

    set latitude=$ZSTRIP($PIECE(pRequest.Coordinates,",",1),"<>W")
    set longitude=$ZSTRIP($PIECE(pRequest.Coordinates,",",2),"<>W")

    // Build the web address
    set path="/v1/forecast?latitude="_latitude_"&longitude="_longitude
    set path=path_"&current=temperature_2m,relative_humidity_2m,precipitation&timezone=auto"
    if 'hasHistory {
        // First time for this warehouse: also ask for 14 days of history
        set path=path_"&hourly=temperature_2m,relative_humidity_2m,precipitation_probability,precipitation&past_days=14&forecast_days=1"
    }

    // Call the weather operation
    set request=##class(Ens.StringContainer).%New()
    set request.StringValue=path
    set sc=..SendRequestSync("WarehouseAPIOperation",request,.operationResponse)
    quit:$$$ISERR(sc) sc

    // Pass the answer to the process that stores it
    set weatherRequest=##class(CrunchCo.Humidity.WarehouseRequest).%New()
    set weatherRequest.WarehouseUid=pRequest.WarehouseUid
    set weatherRequest.WarehouseName=pRequest.WarehouseName
    set weatherRequest.Coordinates=pRequest.Coordinates
    set weatherRequest.Latitude=latitude
    set weatherRequest.Longitude=longitude
    set weatherRequest.WeatherResponse=operationResponse.StringValue
    set sc=..SendRequestSync("HumidityDataProcess",weatherRequest,.dataResponse)
    If $$$ISERR(sc){
        Quit sc
    }
    Quit $$$OK
}

Storage Default
{
<Type>%Storage.Persistent</Type>
}

}
