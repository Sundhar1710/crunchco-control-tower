Class SC.Workbench.Cube.SupplierDeliveryPerformanceCube Extends %DeepSee.CubeDefinition [ DependsOn = SC.Data.SupplyShipment, ProcedureBlock ]
{

XData Cube [ XMLNamespace = "http://www.intersystems.com/deepsee" ]
{
<cube xmlns="http://www.intersystems.com/deepsee" name="SupplierDeliveryPerformanceCube" displayName="Supplier Delivery Performance Cube" disabled="false" abstract="false" sourceClass="SC.Data.SupplyShipment" namedFactNums="false" countMeasureName="%COUNT" bucketSize="8" bitmapChunkInMemory="false" precompute="0" disableListingGroups="false" enableSqlRestrict="false">
  <dimension name="supplierId" displayName="supplier Id" disabled="false" hasAll="false" allCaption="All supplierId" allDisplayName="supplierId" type="data" hidden="false" showHierarchies="default">
    <hierarchy name="H1" disabled="false" hidden="false">
      <level name="supplierid" disabled="false" sourceProperty="supplierId" list="false" useDisplayValue="true" useAsFilter="true" hidden="false" factNumber="2">
      </level>
    </hierarchy>
  </dimension>
  <dimension name="Status" displayName="Status" disabled="false" hasAll="false" allCaption="All Status" allDisplayName="Status" type="data" hidden="false" showHierarchies="default">
    <hierarchy name="H1" disabled="false" hidden="false">
      <level name="status" disabled="false" sourceProperty="status" list="false" useDisplayValue="true" useAsFilter="true" hidden="false" factNumber="3">
      </level>
    </hierarchy>
  </dimension>
  <dimension name="DeliveryClassification" displayName="Delivery Classification" disabled="false" hasAll="false" allCaption="All DeliveryClassification" allDisplayName="DeliveryClassification" type="data" hidden="false" showHierarchies="default">
    <hierarchy name="H1" disabled="false" hidden="false">
      <level name="DeliveryClassification" displayName="DeliveryClassification" disabled="false" sourceExpression="$SELECT(     %source.deliveredDateTime=&quot;&quot;:&quot;Undelivered&quot;,     $ZDATETIMEH(%source.deliveredDateTime,3)&gt;     $ZDATETIMEH(%source.committedTimeOfArrival,3):&quot;Late&quot;,     1:&quot;OnTime&quot; )" list="false" useDisplayValue="true" useAsFilter="true" hidden="false" factNumber="4">
      </level>
    </hierarchy>
  </dimension>
  <measure name="DeliveredShipmentCount" displayName="Delivered Shipment Count" disabled="false" sourceExpression="$SELECT(%source.deliveredDateTime'=&quot;&quot;:1,1:0)" aggregate="SUM" type="integer" hidden="false" searchable="false">
  </measure>
  <measure name="LateDeliveredShipmentCount" displayName="Late Delivered Shipment Count" disabled="false" sourceExpression="$SELECT(     %source.deliveredDateTime'=&quot;&quot;:         $SELECT(             $ZDATETIMEH(%source.deliveredDateTime,3)&gt;             $ZDATETIMEH(%source.committedTimeOfArrival,3):1,             1:0         ),     1:0 )" aggregate="SUM" type="integer" hidden="false" searchable="false">
  </measure>
  <listing name="SupplyShipmentListing" disabled="false" listingType="table" fieldList="requestedTimeOfArrival,committedTimeOfArrival,recordCreatedTime,actualShipDate,lastUpdatedTime,uid,estimatedTimeOfArrival,supplierId,updatedEta,predictedTimeOfArrival,actualTimeOfArrival,carrierId,deliveredDateTime,shipmentCreatedDateTime,recipientName,originLocationId,purchaseOrder,orderCreatedSource,cancelledDateTime,destinationLocationId,latestCoordinate,latestCoordinateTime,inTransitLocation,parentShipmentId,shipperAccountNumber,shipperName,shippingCost,shippingCostCurrency,transportMode,status,substatus,type,weight,weightUom,hoursDelayed,trackStartDateTime,currentStatusCityName,notifyCarrier,freightForwarder,carrierContainer,houseAirwayBill,parcelTrackingNumber,billOfLadingNumber,shipmentCategory,carrierBookingNumber,masterAirWaybillNumber,externalShipmentID,vehicleId,trailerId,vehicleType,emailCopiesOfUpdatesTo,notes,railContainerNumber,trackingServiceProvider,trackingStatus,statusMessage,mobileNumber">
  </listing>
</cube>
}

Parameter DOMAIN;

}
