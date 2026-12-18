Include %occStatus

Class CrunchCo.API.Issue Extends CrunchCo.API.Helper
{

/// Closes an issue in SCO. Humidity and supplier issues both come through here.
ClassMethod CloseIssue(uid As %String) As %Status
{
    return:'..HasCredentials() ..Fail("SCO credentials are not configured")

    // Retrieve the issue
    set path="/api/SC/scdata/v1/issues/"_uid
    set status=..Call("GET",path,,.text)
    return:status=0 ..Fail("Unable to retrieve issue")
    return:status'=200 ..Fail("Issue not found")
    set category={}.%FromJSON(text).%Get("issueCategory")

    // Close it through the native SCO workflow
    set status=..Call("POST","/api/SC/scbi/v1/closeissue/"_uid,{})
    return:status=0 ..Fail("SCO close request failed")
    return:status'=200 ..Fail("Unable to close issue",status)

    set result={"success":1,"uid":(uid),"status":"closed","issueCategory":(category)}

    // Supplier issues also store when they were resolved
    if category="SupplierLateDeliveryRisk" {
        set resolved=..Now()
        set status=..Call("PATCH",path,{"resolvedDate":(resolved)},.text)
        if status=0 {
            return ..Send({"success":0,"closed":1,"error":(text)})
        }
        if (status'=200)&&(status'=201)&&(status'=204) {
            return ..Send({"success":0,"closed":1,"patchStatus":(status),"patchResponse":(text)})
        }
        set result.resolvedDate=resolved
    }

    return ..Send(result)
}

}
