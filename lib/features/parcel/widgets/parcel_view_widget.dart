import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:tayer/common/widgets/address_widget.dart';
import 'package:tayer/features/location/controllers/location_controller.dart';
import 'package:tayer/features/address/controllers/address_controller.dart';
import 'package:tayer/features/address/domain/models/address_model.dart';
import 'package:tayer/features/location/domain/models/zone_response_model.dart';
import 'package:tayer/features/parcel/controllers/parcel_controller.dart';
import 'package:tayer/helper/address_helper.dart';
import 'package:tayer/helper/auth_helper.dart';
import 'package:tayer/helper/responsive_helper.dart';
import 'package:tayer/helper/route_helper.dart';
import 'package:tayer/util/dimensions.dart';
import 'package:tayer/util/images.dart';
import 'package:tayer/util/styles.dart';
import 'package:tayer/common/widgets/custom_dropdown.dart';
import 'package:tayer/common/widgets/custom_text_field.dart';
import 'package:tayer/common/widgets/footer_view.dart';
import 'package:tayer/features/location/screens/pick_map_screen.dart';

class ParcelViewWidget extends StatefulWidget {
  final bool isSender;
  final Widget bottomButton;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController locationController;
  final TextEditingController areaNameController;
  final TextEditingController? guestEmailController;
  final String? countryCode;
  final TextEditingController? productTypeController;
  final TextEditingController? productPriceController;

  const ParcelViewWidget({
    super.key,
    required this.isSender,
    required this.nameController,
    required this.phoneController,
    required this.locationController,
    required this.areaNameController,
    required this.bottomButton,
    required this.countryCode,
    this.guestEmailController,
    this.productTypeController,
    this.productPriceController,
  });

  @override
  State<ParcelViewWidget> createState() => _ParcelViewWidgetState();
}

class _ParcelViewWidgetState extends State<ParcelViewWidget> {
  final FocusNode locationNode = FocusNode();
  final FocusNode nameNode = FocusNode();
  final FocusNode phoneNode = FocusNode();
  final FocusNode areaNameNode = FocusNode();
  final FocusNode guestEmailNode = FocusNode();
  final FocusNode productTypeNode = FocusNode();
  final FocusNode productPriceNode = FocusNode();
  String? _countryCode;
  String? _addressCountryCode;

  @override
  void initState() {
    super.initState();
    _addressCountryCode = null;
    _countryCode = _addressCountryCode ?? widget.countryCode;
  }

  @override
  Widget build(BuildContext context) {
    bool isDesktop = ResponsiveHelper.isDesktop(context);
    _countryCode = _addressCountryCode ?? widget.countryCode;
    String? countryDialCode;

    return SizedBox(
      width: Dimensions.webMaxWidth,
      child: GetBuilder<AddressController>(
        builder: (addressController) {
          return GetBuilder<ParcelController>(
            builder: (parcelController) {
              List<DropdownItem<int>> senderAddressList =
                  _getDropdownAddressList(
                    context: context,
                    addressList: addressController.addressList,
                    isSender: true,
                    pickupAddress: parcelController.pickupAddress,
                    destinationAddress: parcelController.destinationAddress,
                  );
              List<DropdownItem<int>> receiverAddressList =
                  _getDropdownAddressList(
                    context: context,
                    addressList: addressController.addressList,
                    isSender: false,
                    pickupAddress: parcelController.pickupAddress,
                    destinationAddress: parcelController.destinationAddress,
                  );
              List<AddressModel> senderAddress = _getAddressList(
                addressList: addressController.addressList,
                isSender: true,
                pickupAddress: parcelController.pickupAddress,
                destinationAddress: parcelController.destinationAddress,
              );
              List<AddressModel> receiverAddress = _getAddressList(
                addressList: addressController.addressList,
                isSender: false,
                pickupAddress: parcelController.pickupAddress,
                destinationAddress: parcelController.destinationAddress,
              );

              return SingleChildScrollView(
                controller: ScrollController(),
                child: Center(
                  child: FooterView(
                    child: SizedBox(
                      width: Dimensions.webMaxWidth,
                      child: Padding(
                        padding: const EdgeInsets.all(0),
                        child: Column(
                          children: [
                            const SizedBox(height: Dimensions.paddingSizeSmall),

                            Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                              ),
                              padding: const EdgeInsets.all(
                                Dimensions.paddingSizeSmall,
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        widget.isSender
                                            ? 'pickup_location'.tr
                                            : 'delivery_location'.tr,
                                        style: robotoMedium,
                                      ),

                                      TextButton.icon(
                                        onPressed: () async {
                                          if (ResponsiveHelper.isDesktop(
                                            Get.context,
                                          )) {
                                            showGeneralDialog(
                                              context: context,
                                              pageBuilder: (_, __, ___) {
                                                return SizedBox(
                                                  height: 300,
                                                  width: 300,
                                                  child: PickMapScreen(
                                                    fromSignUp: false,
                                                    canRoute: false,
                                                    fromAddAddress: false,
                                                    route: '',
                                                    onPicked: (AddressModel address) async {
                                                      ZoneResponseModel
                                                      responseModel =
                                                          await Get.find<
                                                                LocationController
                                                              >()
                                                              .getZone(
                                                                address.latitude
                                                                    .toString(),
                                                                address
                                                                    .longitude
                                                                    .toString(),
                                                                false,
                                                              );

                                                      AddressModel
                                                      a = AddressModel(
                                                        id: address.id,
                                                        addressType:
                                                            address.addressType,
                                                        contactPersonNumber: address
                                                            .contactPersonNumber,
                                                        contactPersonName: address
                                                            .contactPersonName,
                                                        address:
                                                            address.address,
                                                        latitude:
                                                            address.latitude,
                                                        longitude:
                                                            address.longitude,
                                                        zoneId:
                                                            responseModel
                                                                .isSuccess
                                                            ? responseModel
                                                                  .zoneIds[0]
                                                            : 0,
                                                        zoneIds:
                                                            address.zoneIds,
                                                        method: address.method,
                                                        location:
                                                            address.location,
                                                        zoneData: responseModel
                                                            .zoneData,
                                                      );

                                                      if (parcelController
                                                          .isPickedUp!) {
                                                        parcelController
                                                            .setPickupAddress(
                                                              a,
                                                              true,
                                                            );
                                                      } else {
                                                        parcelController
                                                            .setDestinationAddress(
                                                              a,
                                                            );
                                                      }
                                                    },
                                                  ),
                                                );
                                              },
                                            );
                                          } else {
                                            Get.toNamed(
                                              RouteHelper.getPickMapRoute(
                                                'parcel',
                                                false,
                                              ),
                                              arguments: PickMapScreen(
                                                fromSignUp: false,
                                                fromAddAddress: false,
                                                canRoute: false,
                                                route: '',
                                                onPicked: (AddressModel address) async {
                                                  if (parcelController
                                                      .isPickedUp!) {
                                                    ZoneResponseModel
                                                    responseModel =
                                                        await Get.find<
                                                              LocationController
                                                            >()
                                                            .getZone(
                                                              address.latitude
                                                                  .toString(),
                                                              address.longitude
                                                                  .toString(),
                                                              false,
                                                            );
                                                    AddressModel
                                                    pickupAddress = AddressModel(
                                                      id: address.id,
                                                      addressType:
                                                          address.addressType,
                                                      contactPersonNumber: address
                                                          .contactPersonNumber,
                                                      contactPersonName: address
                                                          .contactPersonName,
                                                      address: address.address,
                                                      latitude:
                                                          address.latitude,
                                                      longitude:
                                                          address.longitude,
                                                      zoneId:
                                                          responseModel
                                                              .isSuccess
                                                          ? responseModel
                                                                .zoneIds[0]
                                                          : 0,
                                                      zoneIds:
                                                          responseModel.zoneIds,
                                                      method: address.method,
                                                      location:
                                                          address.location,
                                                      zoneData: responseModel
                                                          .zoneData,
                                                    );
                                                    parcelController
                                                        .setPickupAddress(
                                                          pickupAddress,
                                                          true,
                                                        );
                                                    parcelController
                                                        .setSenderAddressIndex(
                                                          0,
                                                        );
                                                  } else {
                                                    ZoneResponseModel
                                                    responseModel =
                                                        await Get.find<
                                                              LocationController
                                                            >()
                                                            .getZone(
                                                              address.latitude
                                                                  .toString(),
                                                              address.longitude
                                                                  .toString(),
                                                              false,
                                                            );
                                                    AddressModel
                                                    a = AddressModel(
                                                      id: address.id,
                                                      addressType:
                                                          address.addressType,
                                                      contactPersonNumber: address
                                                          .contactPersonNumber,
                                                      contactPersonName: address
                                                          .contactPersonName,
                                                      address: address.address,
                                                      latitude:
                                                          address.latitude,
                                                      longitude:
                                                          address.longitude,
                                                      zoneId:
                                                          responseModel
                                                              .isSuccess
                                                          ? responseModel
                                                                .zoneIds[0]
                                                          : 0,
                                                      zoneIds:
                                                          responseModel.zoneIds,
                                                      method: address.method,
                                                      location:
                                                          address.location,
                                                      zoneData: responseModel
                                                          .zoneData,
                                                    );
                                                    parcelController
                                                        .setDestinationAddress(
                                                          a,
                                                        );
                                                    parcelController
                                                        .setReceiverAddressIndex(
                                                          0,
                                                        );
                                                  }
                                                },
                                              ),
                                            );
                                          }
                                        },
                                        icon: const Icon(Icons.add, size: 20),
                                        label: Text(
                                          parcelController.isSender
                                              ? 'add_sender_location'.tr
                                              : 'add_receiver_location'.tr,
                                          style: robotoMedium.copyWith(
                                            fontSize: Dimensions.fontSizeSmall,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                  Container(
                                    constraints: BoxConstraints(
                                      minHeight:
                                          ResponsiveHelper.isDesktop(context)
                                          ? 90
                                          : 75,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        Dimensions.radiusDefault,
                                      ),
                                      color: Theme.of(
                                        context,
                                      ).primaryColor.withOpacity(0.1),
                                    ),
                                    child: CustomDropdown<int>(
                                      onChange: (int? value, int index) async {
                                        if (parcelController.isSender) {
                                          ZoneResponseModel responseModel =
                                              await Get.find<
                                                    LocationController
                                                  >()
                                                  .getZone(
                                                    senderAddress[index]
                                                        .latitude
                                                        .toString(),
                                                    senderAddress[index]
                                                        .longitude
                                                        .toString(),
                                                    false,
                                                  );
                                          AddressModel
                                          pickupAddress = AddressModel(
                                            id: senderAddress[index].id,
                                            addressType: senderAddress[index]
                                                .addressType,
                                            contactPersonNumber:
                                                senderAddress[index]
                                                    .contactPersonNumber,
                                            contactPersonName:
                                                senderAddress[index]
                                                    .contactPersonName,
                                            address:
                                                senderAddress[index].address,
                                            latitude:
                                                senderAddress[index].latitude,
                                            longitude:
                                                senderAddress[index].longitude,
                                            zoneId: responseModel.isSuccess
                                                ? responseModel.zoneIds[0]
                                                : 0,
                                            zoneIds: responseModel.zoneIds,
                                            method: senderAddress[index].method,
                                            location:
                                                senderAddress[index].location,
                                            zoneData: responseModel.zoneData,
                                          );
                                          parcelController.setPickupAddress(
                                            pickupAddress,
                                            true,
                                          );
                                          parcelController
                                              .setSenderAddressIndex(index);
                                          widget.locationController.text =
                                              senderAddress[index].location ??
                                              '';
                                          widget.nameController.text =
                                              senderAddress[index]
                                                  .contactPersonName ??
                                              '';
                                          await _splitPhoneNumber(
                                            senderAddress[index]
                                                    .contactPersonNumber ??
                                                '',
                                          );
                                          parcelController.setCountryCode(
                                            _addressCountryCode ??
                                                _countryCode!,
                                            true,
                                          );

                                          // widget.phoneController.text = senderAddress[index].contactPersonNumber ?? '';
                                        } else {
                                          ZoneResponseModel responseModel =
                                              await Get.find<
                                                    LocationController
                                                  >()
                                                  .getZone(
                                                    receiverAddress[index]
                                                        .latitude
                                                        .toString(),
                                                    receiverAddress[index]
                                                        .longitude
                                                        .toString(),
                                                    false,
                                                  );
                                          AddressModel a = AddressModel(
                                            id: receiverAddress[index].id,
                                            addressType: receiverAddress[index]
                                                .addressType,
                                            contactPersonNumber:
                                                receiverAddress[index]
                                                    .contactPersonNumber,
                                            contactPersonName:
                                                receiverAddress[index]
                                                    .contactPersonName,
                                            address:
                                                receiverAddress[index].address,
                                            latitude:
                                                receiverAddress[index].latitude,
                                            longitude: receiverAddress[index]
                                                .longitude,
                                            zoneId: responseModel.isSuccess
                                                ? responseModel.zoneIds[0]
                                                : 0,
                                            zoneIds: responseModel.zoneIds,
                                            method:
                                                receiverAddress[index].method,
                                            location:
                                                receiverAddress[index].location,
                                            zoneData: responseModel.zoneData,
                                          );
                                          parcelController
                                              .setDestinationAddress(a);
                                          parcelController
                                              .setReceiverAddressIndex(index);
                                          widget.locationController.text =
                                              receiverAddress[index].location ??
                                              '';
                                        }
                                      },
                                      dropdownButtonStyle: DropdownButtonStyle(
                                        height: 45,
                                        padding: const EdgeInsets.symmetric(
                                          vertical:
                                              Dimensions.paddingSizeExtraSmall,
                                          horizontal:
                                              Dimensions.paddingSizeExtraSmall,
                                        ),
                                        primaryColor: Theme.of(
                                          context,
                                        ).textTheme.bodyLarge!.color,
                                      ),
                                      dropdownStyle: DropdownStyle(
                                        elevation: 10,
                                        borderRadius: BorderRadius.circular(
                                          Dimensions.radiusDefault,
                                        ),
                                        padding: const EdgeInsets.all(
                                          Dimensions.paddingSizeExtraSmall,
                                        ),
                                      ),
                                      items: parcelController.isSender
                                          ? senderAddressList
                                          : receiverAddressList,
                                      child:
                                          (parcelController.isSender
                                              ? parcelController
                                                        .senderAddressIndex !=
                                                    null
                                              : parcelController
                                                        .receiverAddressIndex !=
                                                    null)
                                          ? AddressWidget(
                                              address: parcelController.isSender
                                                  ? senderAddress[parcelController
                                                        .senderAddressIndex!]
                                                  : receiverAddress[parcelController
                                                        .receiverAddressIndex!],
                                              fromAddress: false,
                                              fromCheckout: true,
                                            )
                                          : Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: Dimensions
                                                        .paddingSizeSmall,
                                                    vertical: Dimensions
                                                        .paddingSizeDefault,
                                                  ),
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.location_on,
                                                    color: Theme.of(
                                                      context,
                                                    ).primaryColor,
                                                  ),
                                                  const SizedBox(
                                                    width: Dimensions
                                                        .paddingSizeSmall,
                                                  ),
                                                  Text(
                                                    'select_destination_address'
                                                        .tr,
                                                    style: robotoMedium,
                                                  ),
                                                ],
                                              ),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(
                                    height: Dimensions.paddingSizeLarge,
                                  ),

                                  Row(
                                    children: [
                                      Expanded(
                                        child: CustomTextField(
                                          titleText: 'area_name'.tr,
                                          labelText: 'area_name'.tr,
                                          inputType: TextInputType.text,
                                          focusNode: areaNameNode,
                                          nextFocus: locationNode,
                                          controller: widget.areaNameController,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(
                                    height: Dimensions.paddingSizeLarge,
                                  ),

                                  Row(
                                    children: [
                                      Expanded(
                                        child: CustomTextField(
                                          titleText: 'detailed_location'.tr,
                                          labelText: 'detailed_location'.tr,
                                          inputType:
                                              TextInputType.streetAddress,
                                          focusNode: locationNode,
                                          nextFocus: productTypeNode,
                                          controller: widget.locationController,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(
                              height: Dimensions.paddingSizeExtraSmall,
                            ),

                            parcelController.isSender
                                ? Container(
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).cardColor,
                                    ),
                                    padding: const EdgeInsets.all(
                                      Dimensions.paddingSizeSmall,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(
                                          height: Dimensions.paddingSizeSmall,
                                        ),

                                        Text(
                                          'product_information'.tr,
                                          style: robotoMedium,
                                        ),
                                        const SizedBox(
                                          height: Dimensions.paddingSizeDefault,
                                        ),

                                        CustomTextField(
                                          labelText: 'product_type'.tr,
                                          titleText: 'product_type'.tr,
                                          inputType: TextInputType.name,
                                          focusNode: productTypeNode,
                                          nextFocus: productPriceNode,
                                          controller:
                                              widget.productTypeController,
                                        ),
                                        const SizedBox(
                                          height: Dimensions.paddingSizeLarge,
                                        ),

                                        CustomTextField(
                                          titleText: 'product_price'.tr,
                                          labelText: 'product_price'.tr,
                                          controller:
                                              widget.productPriceController,
                                          inputType: TextInputType.number,
                                          focusNode: productPriceNode,
                                          nextFocus: nameNode,
                                          inputAction: TextInputAction.done,
                                        ),
                                      ],
                                    ),
                                  )
                                : SizedBox(),

                            const SizedBox(
                              height: Dimensions.paddingSizeExtraSmall,
                            ),

                            Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                              ),
                              padding: const EdgeInsets.all(
                                Dimensions.paddingSizeSmall,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(
                                    height: Dimensions.paddingSizeSmall,
                                  ),

                                  Text(
                                    parcelController.isSender
                                        ? 'sender_information'.tr
                                        : 'receiver_information'.tr,
                                    style: robotoMedium,
                                  ),
                                  const SizedBox(
                                    height: Dimensions.paddingSizeDefault,
                                  ),

                                  CustomTextField(
                                    labelText: parcelController.isSender
                                        ? 'sender_name'.tr
                                        : 'receiver_name'.tr,
                                    titleText: parcelController.isSender
                                        ? 'sender_name'.tr
                                        : 'receiver_name'.tr,
                                    inputType: TextInputType.name,
                                    focusNode: nameNode,
                                    nextFocus: phoneNode,
                                    controller: widget.nameController,
                                  ),
                                  const SizedBox(
                                    height: Dimensions.paddingSizeLarge,
                                  ),

                                  CustomTextField(
                                    titleText: parcelController.isSender
                                        ? 'sender_phone_number'.tr
                                        : 'receiver_phone_number'.tr,
                                    labelText: parcelController.isSender
                                        ? 'sender_phone_number'.tr
                                        : 'receiver_phone_number'.tr,
                                    controller: widget.phoneController,
                                    focusNode: phoneNode,
                                    inputType: TextInputType.phone,
                                    inputAction: AuthHelper.isGuestLoggedIn()
                                        ? TextInputAction.next
                                        : TextInputAction.done,
                                    isPhone: true,
                                    onCountryChanged:
                                        (CountryCode countryCode) {
                                          countryDialCode =
                                              countryCode.dialCode;
                                          parcelController.setCountryCode(
                                            countryDialCode!,
                                            parcelController.isSender,
                                          );
                                        },
                                    countryDialCode:
                                        countryDialCode ?? _countryCode,
                                  ),
                                  SizedBox(
                                    height: AuthHelper.isGuestLoggedIn()
                                        ? Dimensions.paddingSizeLarge
                                        : 0,
                                  ),

                                  AuthHelper.isGuestLoggedIn()
                                      ? CustomTextField(
                                          titleText: parcelController.isSender
                                              ? 'sender_email'.tr
                                              : 'receiver_email'.tr,
                                          labelText: parcelController.isSender
                                              ? 'sender_email'.tr
                                              : 'receiver_email'.tr,
                                          controller:
                                              widget.guestEmailController,
                                          inputType: TextInputType.emailAddress,
                                          focusNode: guestEmailNode,
                                          prefixImage: Images.mail,
                                          inputAction: TextInputAction.done,
                                        )
                                      : const SizedBox(),

                                  const SizedBox(
                                    height: Dimensions.paddingSizeDefault,
                                  ),
                                ],
                              ),
                            ),

                            ResponsiveHelper.isDesktop(context)
                                ? Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: Dimensions.fontSizeSmall,
                                    ),
                                    child: widget.bottomButton,
                                  )
                                : const SizedBox(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  List<DropdownItem<int>> _getDropdownAddressList({
    required BuildContext context,
    required List<AddressModel>? addressList,
    required bool isSender,
    required AddressModel? pickupAddress,
    required AddressModel? destinationAddress,
  }) {
    List<DropdownItem<int>> dropDownAddressList = [];

    if (isSender) {
      dropDownAddressList.add(
        DropdownItem<int>(
          value: 0,
          child: SizedBox(
            width: context.width > Dimensions.webMaxWidth
                ? Dimensions.webMaxWidth - 50
                : context.width - 50,
            child: AddressWidget(
              address: pickupAddress,
              fromAddress: false,
              fromCheckout: true,
            ),
          ),
        ),
      );
    } else {
      if (destinationAddress != null) {
        dropDownAddressList.add(
          DropdownItem<int>(
            value: 0,
            child: SizedBox(
              width: context.width > Dimensions.webMaxWidth
                  ? Dimensions.webMaxWidth - 50
                  : context.width - 50,
              child: AddressWidget(
                address: destinationAddress,
                fromAddress: false,
                fromCheckout: true,
              ),
            ),
          ),
        );
      }
    }

    if (addressList != null && AuthHelper.isLoggedIn()) {
      for (int index = 0; index < addressList.length; index++) {
        dropDownAddressList.add(
          DropdownItem<int>(
            value: index + 1,
            child: SizedBox(
              width: context.width > Dimensions.webMaxWidth
                  ? Dimensions.webMaxWidth - 50
                  : context.width - 50,
              child: AddressWidget(
                address: addressList[index],
                fromAddress: false,
                fromCheckout: true,
              ),
            ),
          ),
        );
      }
    }
    return dropDownAddressList;
  }

  List<AddressModel> _getAddressList({
    required List<AddressModel>? addressList,
    required bool isSender,
    required AddressModel? pickupAddress,
    required AddressModel? destinationAddress,
  }) {
    List<AddressModel> address = [];

    if (isSender) {
      address.add(pickupAddress!);
    } else if (!isSender) {
      if (destinationAddress != null) {
        address.add(destinationAddress);
      }
    }

    if (addressList != null && AuthHelper.isLoggedIn()) {
      for (int index = 0; index < addressList.length; index++) {
        address.add(addressList[index]);
      }
    }
    return address;
  }

  Future<void> _splitPhoneNumber(String number) async {
    try {
      PhoneNumber phoneNumber = PhoneNumber.parse(number);
      _addressCountryCode = '+${phoneNumber.countryCode}';
      widget.phoneController.text = phoneNumber.international.substring(
        _addressCountryCode!.length,
      );
    } catch (e) {
      debugPrint('number can\'t parse : $e');
    }
  }
}
