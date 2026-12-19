Include %occStatus

Class CrunchCo.Data.IssueMetadata Extends %Persistent
{

    Property IssueUID As %String(MAXLEN = 100) [ Required ];

    Property ActionDate As %String(MAXLEN = 50);

    Property ResolvedDate As %String(MAXLEN = 50);

    Index IssueUIDIndex On IssueUID [ Unique ];

    /// Save or update the dates associated with an SCO issue.
    ClassMethod SaveDates(
        uid As %String,
        actionDate As %String,
        resolvedDate As %String
    ) As %Status
    {
        Set rs = ##class(%SQL.Statement).%ExecDirect(
            ,
            "INSERT OR UPDATE INTO CrunchCo_Data.IssueMetadata "_
            "(IssueUID, ActionDate, ResolvedDate) "_
            "VALUES (?, ?, ?)",
            uid,
            actionDate,
            resolvedDate
        )

        If rs.%SQLCODE < 0 {
            Return $$$ERROR($$$GeneralError,"Unable to save issue metadata: "_rs.%Message)
        }

        Return $$$OK
    }

}