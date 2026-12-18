Class CrunchCo.Humidity.WeatherHistory Extends %Persistent
{

Property WarehouseUid As %String(MAXLEN = 256);

Property ObservationTime As %DateTime;

Property Temperature As %Numeric;

Property Humidity As %Numeric;

Property Precipitation As %Numeric;

Property PrecipitationProbability As %Numeric;

Index WarehouseTimeIndex On (WarehouseUid, ObservationTime) [ Unique ];

Storage Default
{
<Data name="WeatherHistoryDefaultData">
<Value name="1">
<Value>%%CLASSNAME</Value>
</Value>
<Value name="2">
<Value>WarehouseUid</Value>
</Value>
<Value name="3">
<Value>ObservationTime</Value>
</Value>
<Value name="4">
<Value>Temperature</Value>
</Value>
<Value name="5">
<Value>Humidity</Value>
</Value>
<Value name="6">
<Value>Precipitation</Value>
</Value>
<Value name="7">
<Value>PrecipitationProbability</Value>
</Value>
</Data>
<DataLocation>^CrunchCo.Hu95BA.WeatherHistoryD</DataLocation>
<DefaultData>WeatherHistoryDefaultData</DefaultData>
<IdLocation>^CrunchCo.Hu95BA.WeatherHistoryD</IdLocation>
<IndexLocation>^CrunchCo.Hu95BA.WeatherHistoryI</IndexLocation>
<StreamLocation>^CrunchCo.Hu95BA.WeatherHistoryS</StreamLocation>
<Type>%Storage.Persistent</Type>
}

}
