Include %occStatus

/// Shared helpers for the Control Tower REST classes. Other classes extend this one.
Class CrunchCo.API.Helper [ Abstract ]
{

/// Web gateway container that serves the SCO API
Parameter GATEWAY = "webgateway";

ClassMethod HasCredentials() As %Boolean
{
    return ($SYSTEM.Util.GetEnviron("CRUNCHCO_SCO_USERNAME")'="")&&($SYSTEM.Util.GetEnviron("CRUNCHCO_SCO_PASSWORD")'="")
}

/// The only place that calls the SCO web API. Returns the HTTP status (0 = the call could not be made).
/// The answer text comes back in "text" (the error text when the status is 0).
ClassMethod Call(method As %String, path As %String, body As %DynamicObject = "", Output text As %String) As %Integer
{
    set text=""
    set req=##class(%Net.HttpRequest).%New()
    set req.Server=..#GATEWAY, req.Port=80, req.Https=0
    set req.Username=$SYSTEM.Util.GetEnviron("CRUNCHCO_SCO_USERNAME")
    set req.Password=$SYSTEM.Util.GetEnviron("CRUNCHCO_SCO_PASSWORD")
    set req.InitiateAuthentication="Basic"
    set req.ContentType="application/json"
    do req.SetHeader("Accept","application/json")
    do:$ISOBJECT(body) req.EntityBody.Write(body.%ToJSON())

    set sc=req.Send(method,path)
    if $$$ISERR(sc) {
        set text=$SYSTEM.Status.GetErrorText(sc)
        return 0
    }
    set text=req.HttpResponse.Data.Read(3000000)
    return req.HttpResponse.StatusCode
}

/// Writes a JSON object as the answer
ClassMethod Send(object As %DynamicObject) As %Status
{
    write object.%ToJSON()
    return $$$OK
}

/// Writes {"success":false,"error":...} (plus the upstream HTTP status when given)
ClassMethod Fail(error As %String, upstreamStatus As %String = "") As %Status
{
    set err={"success":false,"error":(error)}
    do:upstreamStatus'="" err.%Set("upstreamStatus",upstreamStatus)
    return ..Send(err)
}

/// Resolution time stored on supplier issues (same expression as before, kept in one place)
ClassMethod Now() As %String
{
    return $REPLACE($ZTIMESTAMP," ","T")_"Z"
}

}
