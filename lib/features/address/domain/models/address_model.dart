import 'package:tayer/features/location/domain/models/zone_response_model.dart';

class AddressModel {
  int? id;
  String? addressType;
  String? contactPersonNumber;
  String? address;
  String? additionalAddress;
  String? latitude;
  String? longitude;
  int? zoneId;
  List<int>? zoneIds;
  String? method;
  String? contactPersonName;
  String? location;
  String? areaName;
  List<ZoneData>? zoneData;
  List<int>? areaIds;
  String? email;
  String? productType;
  String? productPrice;

  AddressModel({
    this.id,
    this.addressType,
    this.contactPersonNumber,
    this.address,
    this.additionalAddress,
    this.latitude,
    this.longitude,
    this.zoneId,
    this.zoneIds,
    this.method,
    this.contactPersonName,
    this.location,
    this.zoneData,
    this.areaIds,
    this.email,
    this.productType,
    this.productPrice,
    this.areaName,
  });

  AddressModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    addressType = json['address_type'];
    contactPersonNumber = json['contact_person_number'].toString();
    address = json['address'];
    additionalAddress = json['additional_address'];
    latitude = json['latitude'].toString();
    longitude = json['longitude'].toString();
    zoneId = (json['zone_id'] != null && json['zone_id'] != 'null') ? int.parse(json['zone_id'].toString()) : null;
    zoneIds = json['zone_ids']?.cast<int>();
    method = json['_method'];
    contactPersonName = json['contact_person_name'];
    location = json['location'];
    areaName = json['area_name'];
    productType = json['product_type'];
    productPrice = json['product_price'];
    if (json['zone_data'] != null) {
      zoneData = [];
      json['zone_data'].forEach((v) {
        zoneData!.add(ZoneData.fromJson(v));
      });
    }
    areaIds = json['area_ids']?.cast<int>();
    if(json['contact_person_email'] != null) {
      email = json['contact_person_email'];
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['address_type'] = addressType;
    data['contact_person_number'] = contactPersonNumber;
    data['address'] = address;
    data['additional_address'] = additionalAddress;
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    data['zone_id'] = zoneId;
    data['zone_ids'] = zoneIds;
    data['_method'] = method;
    data['contact_person_name'] = contactPersonName;
    data['location'] = location;
    data['area_name'] = areaName;
    data['product_type'] = productType;
    data['product_price'] = productPrice;
    if (zoneData != null) {
      data['zone_data'] = zoneData!.map((v) => v.toJson()).toList();
    }
    data['area_ids'] = areaIds;
    if(email != null) {
      data['contact_person_email'] = email;
    }
    return data;
  }

  AddressModel copyWith({
    int? id,
    String? addressType,
    String? contactPersonNumber,
    String? address,
    String? additionalAddress,
    String? latitude,
    String? longitude,
    int? zoneId,
    List<int>? zoneIds,
    String? method,
    String? contactPersonName,
    String? location,
    List<ZoneData>? zoneData,
    List<int>? areaIds,
    String? email,
    String? productType,
    String? productPrice,
    String? areaName,
  }) {
    return AddressModel(
      id: id ?? this.id,
      addressType: addressType ?? this.addressType,
      contactPersonNumber: contactPersonNumber ?? this.contactPersonNumber,
      address: address ?? this.address,
      additionalAddress: additionalAddress ?? this.additionalAddress,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      zoneId: zoneId ?? this.zoneId,
      zoneIds: zoneIds ?? this.zoneIds,
      method: method ?? this.method,
      contactPersonName: contactPersonName ?? this.contactPersonName,
      location: location ?? this.location,
      zoneData: zoneData ?? this.zoneData,
      areaIds: areaIds ?? this.areaIds,
      email: email ?? this.email,
      productType: productType ?? this.productType,
      productPrice: productPrice ?? this.productPrice,
      areaName: areaName ?? this.areaName,
    );
  }
}
