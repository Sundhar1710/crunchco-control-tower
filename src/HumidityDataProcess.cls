Class CrunchCo.Humidity.HumidityDataProcess Extends Ens.BusinessProcess
{

/// Humidity bands (percent): below 75 normal, 75 up to (not including) 85 warning, 85 and above critical
Parameter WARNINGAT = 75;

Parameter CRITICALAT = 85;

/// How many days of history to keep
Parameter KEEPDAYS = 14;

/// Name of the issue-enabled KPI for critical humidity (the triggerObjectId on its issues)
Parameter CRITICALKPI = "CriticalWarehouseHumidity";

Method OnRequest(pRequest As CrunchCo.Humidity.WarehouseRequest, Output pResponse As Ens.Response) As %Status
{
    try {
        set json={}.%FromJSON(pRequest.WeatherResponse)
        return:json.%Get("error")=1 $$$ERROR($$$GeneralError,"Weather API error: "_json.%Get("reason"))

        set current=json.current
        return:'$ISOBJECT(current) $$$ERROR($$$GeneralError,"Weather answer has no current section")

        set humidity=current.%Get("relative_humidity_2m")
        return:humidity="" $$$ERROR($$$GeneralError,"Weather answer has no current humidity")

        set temperature=current.%Get("temperature_2m")
        set precipitation=current.%Get("precipitation")
        set observedAt=..ToTimestamp(current.%Get("time"))
        set uid=pRequest.WarehouseUid

        // First time for this warehouse: save the 14 days of hourly history
        do:$ISOBJECT(json.hourly) ..SaveHourly(uid,json.hourly,observedAt)

        // Every time: the current reading is a history row too, and updates the monitor row
        do ..SaveHistoryRow(uid,observedAt,temperature,humidity,precipitation,"")
        set before=..CurrentStatus(uid)
        set status=..SaveCurrent(uid,pRequest.WarehouseName,observedAt,temperature,humidity,precipitation)
        do ..PurgeOld()
        do ..TidyIssues(status,uid)
        do:status'=before ..SyncCube()
        return $$$OK
    }
    catch ex {
        return ex.AsStatus()
    }
}

/// Saves every past hour of the answer. Future hours (forecast) are skipped.
ClassMethod SaveHourly(uid As %String, hourly As %DynamicObject, currentTs As %String)
{
    set times=hourly.%Get("time")
    set temps=hourly.%Get("temperature_2m")
    set hums=hourly.%Get("relative_humidity_2m")
    set rain=hourly.%Get("precipitation")
    set probs=hourly.%Get("precipitation_probability")
    for i=0:1:times.%Size()-1 {
        set ts=..ToTimestamp(times.%Get(i))
        continue:(ts]currentTs)||(hums.%Get(i)="")
        set prob=$SELECT($ISOBJECT(probs):probs.%Get(i),1:"")
        do ..SaveHistoryRow(uid,ts,temps.%Get(i),hums.%Get(i),rain.%Get(i),prob)
    }
}

/// One row per warehouse per observation time (unique index WarehouseTimeIndex)
ClassMethod SaveHistoryRow(uid As %String, ts As %String, temp, hum, rain, prob)
{
    do ..Exec("INSERT OR UPDATE INTO CrunchCo_Humidity.WeatherHistory (WarehouseUid, ObservationTime, Temperature, Humidity, Precipitation, PrecipitationProbability) VALUES (?,?,?,?,?,?)",uid,ts,temp,hum,rain,prob)
}

/// One row per warehouse. Returns the humidity status (NORMAL, WARNING or CRITICAL).
ClassMethod SaveCurrent(uid As %String, name As %String, ts As %String, temp, hum, rain) As %String
{
    set status=$SELECT(hum<..#WARNINGAT:"NORMAL",hum<..#CRITICALAT:"WARNING",1:"CRITICAL")
    do ..Exec("INSERT OR UPDATE INTO SC_Data.WarehouseHumidity (uid, warehousename, observationtime, temperature, humidity, precipitation, humiditystatus) VALUES (?,?,?,?,?,?,?)",uid,name,ts,temp,hum,rain,status)
    return status
}

/// SCO closes an issue by itself when the KPI condition stops being true, but it does not
/// open a new issue for the same KPI and record while that closed one exists.
/// So when a warehouse turns critical again, remove its auto-closed issues.
/// A problem here must never stop the pipeline, so it is only logged.
/// Status stored for this warehouse before the new reading ("" if none)
ClassMethod CurrentStatus(uid As %String) As %String
{
    set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT humiditystatus FROM SC_Data.WarehouseHumidity WHERE uid = ?",uid)
    return $SELECT(rs.%Next():rs.%Get("humiditystatus"),1:"")
}

/// SCO will not open a new issue while a closed one exists for the same KPI and record.
/// CRITICAL: remove issues SCO closed by itself, so a fresh one can open.
/// Not critical: remove issues Sam closed by hand, so the next critical period starts clean.
ClassMethod TidyIssues(status As %String, uid As %String)
{
    set type=$SELECT(status="CRITICAL":"noLongerValid",1:"manual")
    try {
        do ..Exec("DELETE FROM SC_Data.Issue WHERE status = 'closed' AND resolutionType = ? AND triggerObjectId = ? AND impactedObjectId = ?",type,..#CRITICALKPI,uid)
    }
    catch ex {
        do ##class(Ens.Util.Log).LogWarning($CLASSNAME(),"TidyIssues","Could not tidy issues: "_ex.DisplayString())
    }
}

/// Brings the cube up to date without emptying it
ClassMethod SyncCube()
{
    do ##class(%DeepSee.Utils).%SynchronizeCube("WarehouseHumidityCube",1,.facts)
}

/// Deletes history older than KEEPDAYS days (from midnight of that day)
ClassMethod PurgeOld()
{
    set cutoff=$ZDATE(+$HOROLOG-..#KEEPDAYS,3)_" 00:00:00"
    do ..Exec("DELETE FROM CrunchCo_Humidity.WeatherHistory WHERE ObservationTime < ?",cutoff)
}

/// "2026-12-12T14:00" -> "2026-12-12 14:00:00"
ClassMethod ToTimestamp(t As %String) As %String
{
    set t=$REPLACE(t,"T"," ")
    if $LENGTH(t)=16 { set t=t_":00" }
    return t
}

/// Runs one SQL statement and throws if it fails
ClassMethod Exec(sql As %String, args...)
{
    set rs=##class(%SQL.Statement).%ExecDirect(,sql,args...)
    if rs.%SQLCODE<0 {
        throw ##class(%Exception.SQL).CreateFromSQLCODE(rs.%SQLCODE,rs.%Message)
    }
}

Storage Default
{
<Type>%Storage.Persistent</Type>
}

}
