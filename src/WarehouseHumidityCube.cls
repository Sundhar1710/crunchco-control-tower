/// Current humidity status across active warehouses
Class SC.Workbench.Cube.WarehouseHumidityCube Extends %DeepSee.CubeDefinition [ DependsOn = SC.Data.WarehouseHumidity, ProcedureBlock ]
{

/// Current humidity status across active warehouses
XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube xmlns="http://www.intersystems.com/deepsee" name="WarehouseHumidityCube" displayName="Warehouse Humidity" description="Current humidity status across active warehouses" disabled="false" abstract="false" sourceClass="SC.Data.WarehouseHumidity" namedFactNums="false" countMeasureName="%COUNT" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disableListingGroups="false" enableSqlRestrict="false">
  <dimension name="Warehouse" displayName="Warehouse Name" disabled="false" hasAll="false" allCaption="All Warehouse" allDisplayName="Warehouse" type="data" hidden="false" showHierarchies="default">
    <hierarchy name="H1" disabled="false" hidden="false">
      <level name="warehouse name" disabled="false" sourceProperty="warehousename" list="false" useDisplayValue="true" useAsFilter="true" hidden="false" factNumber="2">
      </level>
    </hierarchy>
  </dimension>
  <dimension name="HumidityStatus" displayName="Humidity Status" disabled="false" hasAll="false" allCaption="All HumidityStatus" allDisplayName="HumidityStatus" type="data" hidden="false" showHierarchies="default">
    <hierarchy name="H1" disabled="false" hidden="false">
      <level name="humidity status" disabled="false" sourceProperty="humiditystatus" list="false" useDisplayValue="true" useAsFilter="true" hidden="false" factNumber="3">
      </level>
    </hierarchy>
  </dimension>
  <measure name="humidity" displayName="Humidity" disabled="false" sourceProperty="humidity" aggregate="MAX" type="number" hidden="false" searchable="false">
  </measure>
  <measure name="AverageHumidity" displayName="Average Humidity" disabled="false" sourceProperty="humidity" aggregate="AVG" type="number" hidden="false" searchable="false">
  </measure>
  <measure name="MaxHumidity" displayName="Max Humidity" disabled="false" sourceProperty="humidity" aggregate="MAX" type="number" hidden="false" searchable="false">
  </measure>
  <listing name="WarehouseHumidityListing" disabled="false" listingType="table" fieldList="uid,humidity,recordCreatedTime,humiditystatus,lastUpdatedTime,observationtime,precipitation,temperature,warehousename">
  </listing>
</cube>
}

Parameter DOMAIN;

}
