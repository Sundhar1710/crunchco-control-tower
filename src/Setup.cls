Include %occStatus

/// One-time setup for a clean SCO install. Safe to run more than once.
Class CrunchCo.Loader.Setup
{

ClassMethod Run() As %Status
{
    Set sc=..ConfigureUser()
    If $$$ISERR(sc) Quit sc
    Set sc=..CreateSSL()
    If $$$ISERR(sc) Quit sc
    Set sc=..CreateWebApp()
    If $$$ISERR(sc) Quit sc
    Set sc=..GrantAPIAccess()
    If $$$ISERR(sc) Quit sc
    Set sc=..RegisterProduction()
    If $$$ISERR(sc) Quit sc
    Set sc=..LoadKPIs()
    If $$$ISERR(sc) Quit sc
    Set sc=..CreateTasks()
    Quit sc
}

/// Client SSL config used by the weather operation (api.open-meteo.com)
ClassMethod CreateSSL() As %Status
{
    New $Namespace
    Set $Namespace="%SYS"
    Set exists=##class(Security.SSLConfigs).Exists("OpenMeteoClient",.sslConfig,.sslStatus)
    If exists {
        Write !,"SSL config OpenMeteoClient already exists."
        Quit $$$OK
    }
    Set props("Description")="Client SSL config for Open-Meteo (CrunchCo)"
    Set props("Type")=0
    Set props("VerifyPeer")=0
    Set props("Protocols")=24
    Set sc=##class(Security.SSLConfigs).Create("OpenMeteoClient",.props)
    Write !,"SSL config created: ",sc
    Quit sc
}

/// Creates the CrunchCo REST application in the SC namespace.
ClassMethod CreateWebApp() As %Status
{
    New $Namespace
    Set $Namespace="%SYS"

    Set name="/crunchco-api"

    Set exists=##class(Security.Applications).Exists(name,.app,.status)

    If exists {
        Write !,"Web application already exists: ",name
        Quit $$$OK
    }

    Kill props

    Set props("Name")="/crunchco-api"
    Set props("Description")="central router for crunchco api "
    Set props("NameSpace")="SC"
    Set props("DispatchClass")="CrunchCo.API.Router"
    Set props("Type")=2
    Set props("MatchRoles")=":%DB_SC"
    Set props("Enabled")=1
    Set props("AutheEnabled")=64
    Set props("AutoCompile")=1
    Set props("CSPZENEnabled")=1
    Set props("CSRFToken")=1
    Set props("CookiePath")="/crunchco-api/"
    Set props("InbndWebServicesEnabled")=1
    Set props("LockCSPName")=1
    Set props("Recurse")=1
    Set props("ServeFiles")=1
    Set props("SessionScope")=2
    Set props("Timeout")=900
    Set props("Type")=2
    Set props("UseCookies")=2
    Set props("UserCookieScope")=2

    Set sc=##class(Security.Applications).Create(name,.props)

    Write !,"Web application creation status: ",sc,!

    Quit sc
}

/// Grant the SQL permissions required by the CrunchCo application.
ClassMethod GrantAPIAccess() As %Status
{
    New $Namespace
    Set $Namespace="SC"

    Write !,"Configuring CrunchCo SQL permissions..."

    Set sc=..GrantTableAccess("SC_Data.WarehouseHumidity","SELECT, INSERT, UPDATE")
    If $$$ISERR(sc) Quit sc

    Set sc=..GrantTableAccess("SC_Data.Issue","SELECT, DELETE, UPDATE")
    If $$$ISERR(sc) Quit sc

    Set sc=..GrantTableAccess("CrunchCo_Humidity.WeatherHistory","SELECT, INSERT, UPDATE, DELETE")
    If $$$ISERR(sc) Quit sc

    Do ..GrantTableAccess("CrunchCo_Data.IssueMetadata","SELECT, INSERT, UPDATE")
    If $$$ISERR(sc) Quit sc

    Set sc=..GrantTableAccess("SC_Data.ProductInventory","SELECT")
    If $$$ISERR(sc) Quit sc

    Set sc=..GrantTableAccess("SC_Data.Product","SELECT")
    If $$$ISERR(sc) Quit sc

    Set sc=..GrantTableAccess("SC_Data.InventoryThreshold","SELECT")
    If $$$ISERR(sc) Quit sc

    Set sc=..GrantTableAccess("SC_Data.SupplyShipment","SELECT")
    If $$$ISERR(sc) Quit sc

    Set sc=..GrantTableAccess("SC_Data.Supplier","SELECT")
    If $$$ISERR(sc) Quit sc

    Set sc=..GrantTableAccess("SC_Data.Location","SELECT")
    If $$$ISERR(sc) Quit sc

    Write !,"CrunchCo SQL permissions configured successfully."
    Quit $$$OK
}

/// Grant specified SQL privileges on one table to UnknownUser.
ClassMethod GrantTableAccess(table As %String, privileges As %String) As %Status
{
    Set sql="GRANT "_privileges_" ON "_table_" TO UnknownUser"

    Set rs=##class(%SQL.Statement).%ExecDirect(,sql)

    If rs.%SQLCODE<0 {
        Write !,"Permission grant failed: ",table
        Write !,"SQL error: ",rs.%Message
        Quit $$$ERROR(5001,"SQL permission grant failed for "_table_": "_rs.%Message)
    }

    Write !,"Granted ",privileges," on ",table
    Quit $$$OK
}

/// Ensure custom CrunchCo columns exist in the SCO Issue table.
ClassMethod EnsureIssueCustomColumns() As %Status
{
    New $Namespace
    Set $Namespace="SC"

    Write !,"Checking custom Issue columns..."

    Set sc=..EnsureIssueColumn("actionDate")
    If $$$ISERR(sc) Quit sc

    Set sc=..EnsureIssueColumn("resolvedDate")
    If $$$ISERR(sc) Quit sc

    Write !,"Custom Issue columns configured successfully."
    Quit $$$OK
}

/// Add a custom Issue column only when it does not already exist.
ClassMethod EnsureIssueColumn(column As %String) As %Status
{
    Set rs=##class(%SQL.Statement).%ExecDirect(,
        "SELECT COUNT(*) AS C FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'SC_Data' AND TABLE_NAME = 'Issue' AND COLUMN_NAME = ?",
        column)

    If rs.%SQLCODE<0 {
        Quit $$$ERROR(5001,"Unable to inspect Issue column "_column_": "_rs.%Message)
    }

    Do rs.%Next()

    If rs.%Get("C")>0 {
        Write !,"Issue column already exists: ",column
        Quit $$$OK
    }

    Set sql="ALTER TABLE SC_Data.Issue ADD COLUMN "_column_" VARCHAR(50)"
    Set rs=##class(%SQL.Statement).%ExecDirect(,sql)

    If rs.%SQLCODE<0 {
        Quit $$$ERROR(5001,"Unable to create Issue column "_column_": "_rs.%Message)
    }

    Write !,"Created Issue column: ",column
    Quit $$$OK
}

/// Loads the three CrunchCo KPIs, only if the KPI table is empty
ClassMethod LoadKPIs() As %Status
{
    Set rs=##class(%SQL.Statement).%ExecDirect(,"SELECT COUNT(*) AS C FROM SC_Core_Analytics_KPI.KpiDefinition")
    Do rs.%Next()
    If rs.C>0 {
        Write !,"KPIs already exist (",rs.C,"), skipping KPI load."
        Quit $$$OK
    }
    Set file="/tmp/CrunchCo/KpiData.xml"
    If '##class(%File).Exists(file){
        Quit $$$ERROR(5001,"KPI data file not found: "_file)
    }
    Set sc=$SYSTEM.OBJ.Import(file,"/nodisplay")
    If $$$ISERR(sc) Quit sc
    For c="KpiDefinition","KpiDimension","DeepseeKpiSpec" {
        Set sc=$ClassMethod("SC.Core.Analytics.KPI."_c,"%BuildIndices")
        If $$$ISERR(sc) Quit
    }
    Write !,"KPIs loaded."
    Quit sc
}

/// Adds the four CrunchCo components to the built-in SCO production
ClassMethod RegisterProduction() As %Status
{
    Set prodName="SC.Core.BP.SCDefaultProduction"
    Set prod=##class(Ens.Config.Production).%OpenId(prodName)
    If '$IsObject(prod) Quit $$$ERROR(5001,"Production not found: "_prodName)

    Do ..AddItem(prod,"WarehouseAPIService","CrunchCo.Humidity.WarehouseAPIService",$ListBuild($ListBuild("Adapter","CallInterval","3600")))
    Do ..AddItem(prod,"WarehouseAPIProcess","CrunchCo.Humidity.WarehouseAPIProcess","")
    Do ..AddItem(prod,"WarehouseAPIOperation","CrunchCo.Humidity.WarehouseAPIOperation",$ListBuild($ListBuild("Adapter","HTTPServer","api.open-meteo.com"),$ListBuild("Adapter","HTTPPort","443"),$ListBuild("Adapter","SSLConfig","OpenMeteoClient")))
    Do ..AddItem(prod,"HumidityDataProcess","CrunchCo.Humidity.HumidityDataProcess","")

    Set sc=prod.%Save()
    If $$$ISERR(sc) Quit sc

    // Start the production, or update it if it is already running
    Do ##class(Ens.Director).GetProductionStatus(.running,.state)
    If (state=1) {
        Set sc=##class(Ens.Director).UpdateProduction()
    } Else {
        Set sc=##class(Ens.Director).StartProduction(prodName)
    }
    Write !,"Production start/update: ",sc
    Quit sc
}

ClassMethod AddItem(prod As Ens.Config.Production, name As %String, class As %String, settings As %List)
{
    For i=1:1:prod.Items.Count() {
        If prod.Items.GetAt(i).Name=name {
            Write !,"Item already exists: ",name
            Quit
        }
    }
    If $Get(i)'="",i'="",i<=prod.Items.Count(),prod.Items.GetAt(i).Name=name Quit
    Set item=##class(Ens.Config.Item).%New()
    Set item.Name=name
    Set item.ClassName=class
    Set item.PoolSize=1
    Set item.Enabled=1
    For j=1:1:$ListLength(settings) {
        Set one=$List(settings,j)
        Set s=##class(Ens.Config.Setting).%New()
        Set s.Target=$List(one,1)
        Set s.Name=$List(one,2)
        Set s.Value=$List(one,3)
        Do item.Settings.Insert(s)
    }
    Do prod.Items.Insert(item)
    Write !,"Item added: ",name
}

/// Create or update the CrunchCo scheduled tasks.
ClassMethod CreateTasks() As %Status
{
    Set sc=..AddTask("CrunchCo_CubeSync","CrunchCo.Loader.CubeSync",2,0)
    If $$$ISERR(sc) Quit sc

    Set sc=..AddTask("updateKPIissue","SC.Core.Tasks.UpdateKPIIssue",1,86399)
    If $$$ISERR(sc) Quit sc

    Quit $$$OK
}

/// Create or update one scheduled task.
ClassMethod AddTask(name As %String, className As %String, minutes As %Integer, endTime As %Integer) As %Status
{
    New $Namespace
    Set $Namespace="%SYS"

    Set id=##class(%SYS.Task).FindId(name)

    If id'="" {
        Set task=##class(%SYS.Task).%OpenId(id)
    } Else {
        Set task=##class(%SYS.Task).%New()
    }

    Set task.Name=name
    Set task.NameSpace="SC"
    Set task.TaskClass=className
    Set task.RunAsUser="SuperUser"

    Set task.TimePeriod=0
    Set task.TimePeriodEvery=1
    Set task.DailyFrequency=1
    Set task.DailyFrequencyTime=0
    Set task.DailyIncrement=minutes
    Set task.DailyStartTime=0
    Set task.DailyEndTime=endTime
    Set task.StartDate=+$Horolog
    Set task.Suspended=0

    Set sc=task.%Save()

    If $$$ISERR(sc) {
        Write !,"Task setup failed: ",name
        Quit sc
    }

    Write !,"Task configured: ",name
    Quit $$$OK
}

/// Configure the default judge login on a fresh SCO installation.
ClassMethod ConfigureUser() As %Status
{
    New $Namespace
    Set $Namespace="%SYS"

    Kill props

    Set sc=##class(Security.Users).Get("SuperUser",.props)
    If $$$ISERR(sc) {
        Write !,"Unable to retrieve SuperUser configuration: ",sc
        Quit sc
    }

    Set changed=0

    // On a fresh installation, set the documented password
    // and clear the forced password-change requirement.
    If +$Get(props("ChangePassword"))'=0 {
        Set props("Password")="sys"
        Set props("ChangePassword")=0
        Set changed=1
    }

    // Make sure the judge account is enabled.
    If +$Get(props("Enabled"))'=1 {
        Set props("Enabled")=1
        Set changed=1
    }

    If 'changed {
        Write !,"SuperUser is already configured."
        Quit $$$OK
    }

    Set sc=##class(Security.Users).Modify("SuperUser",.props)

    If $$$ISERR(sc) {
        Write !,"SuperUser configuration failed: ",sc
        Quit sc
    }

    Write !,"SuperUser configured successfully."
    Write !,"Username: SuperUser"
    Write !,"Password: sys"
    Write !,"Forced password change: disabled"

    Quit $$$OK
}

}
