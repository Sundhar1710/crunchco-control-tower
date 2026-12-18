Include %occStatus

Class CrunchCo.Loader.CubeSync Extends %SYS.Task.Definition
{

Method OnTask() As %Status
{
    Set pFactsUpdated = 0
    Set cubeList = "SalesOrderCube,SupplierDeliveryPerformanceCube,WarehouseHumidityCube"
    Set sc = ##class(%DeepSee.Utils).%SynchronizeCube(cubeList,1,.pFactsUpdated)
    Return:$$$ISERR(sc) sc
    Return $$$OK
}

}
