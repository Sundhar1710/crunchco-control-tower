Class CrunchCo.Humidity.WarehouseAPIOperation Extends Ens.BusinessOperation
{

Parameter ADAPTER = "EnsLib.HTTP.OutboundAdapter";

Method OnMessage(pRequest As Ens.StringContainer, Output pResponse As Ens.StringContainer) As %Status
{
    set pResponse = ##class(Ens.StringContainer).%New()
    set sc=..Adapter.GetURL(pRequest.StringValue,.httpResponse,"")
    quit:$$$ISERR(sc) sc
    set pResponse.StringValue=httpResponse.Data.Read(3000000)
    quit $$$OK
}

}
