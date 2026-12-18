Class CrunchCo.Humidity.WarehouseRequest Extends Ens.Request
{

Property WarehouseUid As %String(MAXLEN = 256);

Property WarehouseName As %String(MAXLEN = 256);

Property Coordinates As %String(MAXLEN = 128);

Property Latitude As %String;

Property Longitude As %String;

Property WeatherResponse As %String(MAXLEN = 3000000);

Storage Default
{
<Data name="WarehouseRequestDefaultData">
<Subscript>"WarehouseRequest"</Subscript>
<Value name="1">
<Value>WarehouseUid</Value>
</Value>
<Value name="2">
<Value>WarehouseName</Value>
</Value>
<Value name="3">
<Value>Coordinates</Value>
</Value>
<Value name="4">
<Value>Latitude</Value>
</Value>
<Value name="5">
<Value>Longitude</Value>
</Value>
<Value name="6">
<Value>WeatherResponse</Value>
</Value>
<Value name="7">
<Value>IncludesHistory</Value>
</Value>
</Data>
<DefaultData>WarehouseRequestDefaultData</DefaultData>
<Type>%Storage.Persistent</Type>
}

}
