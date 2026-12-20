Include %occStatus

Class CrunchCo.API.Issue Extends CrunchCo.API.Helper
{

/// Closes an issue in SCO and saves its dates in CrunchCo metadata.
ClassMethod CloseIssue(uid As %String) As %Status
{
    Return:'..HasCredentials() ..Fail("SCO credentials are not configured")

    // Retrieve the original SCO issue.
    Set path = "/api/SC/scdata/v1/issues/"_uid
    Set status = ..Call("GET",path,,.text)

    Return:status=0 ..Fail("Unable to retrieve issue")
    Return:status'=200 ..Fail("Issue not found")

    Set issue = {}.%FromJSON(text)
    Set category = issue.%Get("issueCategory")
    Set actionDate = issue.%Get("recordCreatedTime")

    // Close using the native SCO workflow.
    Set status = ..Call(
        "POST",
        "/api/SC/scbi/v1/closeissue/"_uid,
        {},
        .closeResponse
    )

    If status=0 {
        Return ..Fail("SCO close request failed")
    }

    If (status'=200)&&(status'=204) {
        Return ..Send({
            "success":0,
            "error":"Unable to close issue",
            "httpStatus":(status),
            "response":(closeResponse)
        })
    }

    // Capture the resolution timestamp.
    Set resolvedDate = $ZDATETIME($ZTIMESTAMP,3,1)
    Set resolvedDate = $REPLACE(resolvedDate," ","T")_"Z"

    // Save both dates in CrunchCo's metadata table.
    Set metadataStatus = ##class(CrunchCo.Data.IssueMetadata).SaveDates(
        uid,
        actionDate,
        resolvedDate
    )

    Set result = {
        "success":1,
        "uid":(uid),
        "status":"closed",
        "issueCategory":(category),
        "actionDate":(actionDate),
        "resolvedDate":(resolvedDate)
    }

    If $$$ISERR(metadataStatus) {
        Set result.metadataWarning = "Issue closed in SCO, but metadata could not be saved"
    }

    Return ..Send(result)
}

}
