/// 
Class SC.Data.WarehouseHumidity Extends SC.Core.Data.CustomObjectBase [ Not ProcedureBlock ]
{

Parameter DSTIME = "AUTO";

/// the percent
Property humidity As %Integer;

/// NORMAL, WARNING or CRITICAL
Property humiditystatus As %String(MAXLEN = "");

/// when the reading was taken
Property observationtime As %DateTime;

Property precipitation As %Integer;

Property temperature As %Integer;

/// for display
Property warehousename As %String(MAXLEN = "");

Storage Default
{
<Data name="WarehouseHumidityDefaultData">
<Value name="1">
<Value>%%CLASSNAME</Value>
</Value>
<Value name="2">
<Value>uid</Value>
</Value>
<Value name="3">
<Value>recordCreatedTime</Value>
</Value>
<Value name="4">
<Value>lastUpdatedTime</Value>
</Value>
<Value name="5">
<Value>humidity</Value>
</Value>
<Value name="6">
<Value>humiditystatus</Value>
</Value>
<Value name="7">
<Value>observationtime</Value>
</Value>
<Value name="8">
<Value>precipitation</Value>
</Value>
<Value name="9">
<Value>temperature</Value>
</Value>
<Value name="10">
<Value>warehousename</Value>
</Value>
<Value name="11">
<Value>warehouseuid</Value>
</Value>
</Data>
<DataLocation>^SC.Data.WarehouseHumidityD</DataLocation>
<DefaultData>WarehouseHumidityDefaultData</DefaultData>
<IdLocation>^SC.Data.WarehouseHumidityD</IdLocation>
<IndexLocation>^SC.Data.WarehouseHumidityI</IndexLocation>
<StreamLocation>^SC.Data.WarehouseHumidityS</StreamLocation>
<Type>%Storage.Persistent</Type>
}

}
