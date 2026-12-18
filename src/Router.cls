Class CrunchCo.API.Router Extends %CSP.REST
{

Parameter CONTENTTYPE = "application/json";

Parameter CHARSET = "utf-8";

XData UrlMap [ XMLNamespace = "http://www.intersystems.com/urlmap" ]
{
<Routes>
    <Route Url="/humidity" Method="GET" Call="CrunchCo.API.Dashboard:GetHumidity"/>
    <Route Url="/issues" Method="GET" Call="CrunchCo.API.Dashboard:GetIssues"/>
    <Route Url="/issues/:uid/close" Method="POST" Call="CrunchCo.API.Issue:CloseIssue"/>
    <Route Url="/next-expiring" Method="GET" Call="CrunchCo.API.NextLot:GetNextExpiringLot"/>
    <Route Url="/next-expiring/:productId" Method="GET" Call="CrunchCo.API.NextLot:GetNextExpiringLot"/>
    <Route Url="/humidity-history/:warehouseUid" Method="GET" Call="CrunchCo.API.HumidityHistory:GetHistory"/>
    <Route Url="/supplier-performance" Method="GET" Call="CrunchCo.API.SupplierPerformance:GetSupplierOnTimeDelivery"/>
    <Route Url="/supplier-late-delivery-risk" Method="GET" Call="CrunchCo.API.SupplierPerformance:GetSupplierLateDeliveryRisk"/>
    <Route Url="/supplier-late-delivery-issues/process" Method="POST" Call="CrunchCo.API.SupplierPerformance:ProcessSupplierLateDeliveryIssues"/>
    <Route Url="/revenue" Method="GET" Call="CrunchCo.API.SupplierPerformance:GetTotalRevenue"/>
</Routes>
}

}
