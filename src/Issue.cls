Include %occStatus

Class CrunchCo.API.Issue Extends CrunchCo.API.Helper
{

/// Closes an issue in SCO and saves its dates in CrunchCo metadata.
ClassMethod CloseIssue(uid As %String) As %Status
{
    Return:'..HasCredentials() ..Fail("SCO credentials are not configured")

    // Retrieve the original SCO issue.
    Set path = "/api/SC/scdata/v1/issues/"_uid
    Set status = ..Call("GET", path,,.text)

    Return:status=0 ..Fail("Unable to retrieve issue")
    Return:status'=200 ..Fail("Issue not found")

    Set issue = {}.%FromJSON(text)
    Set category = issue.%Get("issueCategory")

    // Use SCO's original creation timestamp as ActionDate.
    Set actionDate = issue.%Get("recordCreatedTime")

    // Close the issue using the native SCO workflow.
    Set status = ..Call(
        "POST",
        "/api/SC/scbi/v1/closeissue/"_uid,
        {}
    )

    Return:status=0 ..Fail("SCO close request failed")
    Return:status'=200 ..Fail("Unable to close issue",status)

    // Capture the resolution timestamp.
    Set resolved = ..Now()

    // Preserve the existing supplier-specific SCO update.
    If category="SupplierLateDeliveryRisk" {
        Set status = ..Call(
            "PATCH",
            path,
            {"resolvedDate":(resolved)},
            .text
        )

        If status=0 {
            Return ..Send({
                "success":0,
                "closed":1,
                "error":(text)
            })
        }

        If (status'=200)&&(status'=201)&&(status'=204) {
            Return ..Send({
                "success":0,
                "closed":1,
                "patchStatus":(status),
                "patchResponse":(text)
            })
        }
    }

    // Save dates in our own metadata table.
    Set metadataStatus = ##class(CrunchCo.Data.IssueMetadata).SaveDates(
        uid,
        actionDate,
        resolved
    )

    Set result = {
        "success":1,
        "uid":(uid),
        "status":"closed",
        "issueCategory":(category),
        "actionDate":(actionDate),
        "resolvedDate":(resolved)
    }

    // SCO closure succeeded even if our metadata save failed.
    If $$$ISERR(metadataStatus) {
        Set result.metadataWarning = "Issue closed, but metadata could not be saved"
    }

    Return ..Send(result)
}

}