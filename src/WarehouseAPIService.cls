Class CrunchCo.Humidity.WarehouseAPIService Extends Ens.BusinessService
{

Parameter ADAPTER = "Ens.InboundAdapter";

Method OnProcessInput(pInput As %RegisteredObject, Output pOutput As %RegisteredObject) As %Status
{
        Set pOutput = ""

        Set sql = "SELECT uid, name, coordinates FROM SC_Data.Location "
        Set sql = sql_"WHERE type = ? AND status = ?"

        Set stmt = ##class(%SQL.Statement).%New()
        Set sc = stmt.%Prepare(sql)
        If $SYSTEM.Status.IsError(sc) {
            Quit sc
        }
        Set rs = stmt.%Execute("Warehouse", "Active")

        While rs.%Next() {
            Set uid = rs.%Get("uid")
            Set name = rs.%Get("name")
            Set coordinates = rs.%Get("coordinates")

            Set request = ##class(CrunchCo.Humidity.WarehouseRequest).%New()
            Set request.WarehouseUid = uid
            Set request.WarehouseName = name
            Set request.Coordinates = coordinates

            Set sc = ..SendRequestAsync("WarehouseAPIProcess",request)

            If $SYSTEM.Status.IsError(sc) {
                $$$LOGERROR("Failed to send warehouse: "_uid)
            }
        }

        Quit $$$OK
}

}
