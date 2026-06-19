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
  final TextEditingController? secondaryAreaNameController;
  final TextEditingController? guestEmailController;
  final String? countryCode;
  final TextEditingController? productTypeController;
  final TextEditingController? productPriceController;
  final bool showLocationSection;
  final bool showAreaNameField;
  final bool showDetailedLocationField;
  final bool showProductInfoSection;
  final bool showContactInfoSection;
  final bool enableInternalScroll;
  final bool useFooterView;
  final bool compactSpacing;

  const ParcelViewWidget({
    super.key,
    required this.isSender,
    required this.nameController,
    required this.phoneController,
    required this.locationController,
    required this.areaNameController,
    this.secondaryAreaNameController,
    required this.bottomButton,
    required this.countryCode,
    this.guestEmailController,
    this.productTypeController,
    this.productPriceController,
    this.showLocationSection = true,
    this.showAreaNameField = true,
    this.showDetailedLocationField = true,
    this.showProductInfoSection = true,
    this.showContactInfoSection = true,
    this.enableInternalScroll = true,
    this.useFooterView = true,
    this.compactSpacing = false,
  });

  @override
  State<ParcelViewWidget> createState() => _ParcelViewWidgetState();
}

class _ParcelViewWidgetState extends State<ParcelViewWidget> {
  final FocusNode locationNode = FocusNode();
  final FocusNode nameNode = FocusNode();
  final FocusNode phoneNode = FocusNode();
  final FocusNode areaNameNode = FocusNode();
  final FocusNode secondaryAreaNameNode = FocusNode();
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
    _countryCode = _addressCountryCode ?? widget.countryCode;
    String? countryDialCode;
    final double sectionPadding = widget.compactSpacing
        ? Dimensions.paddingSizeSmall
        : Dimensions.paddingSizeDefault;
    final double sectionSpacing = widget.compactSpacing
        ? Dimensions.paddingSizeSmall
        : Dimensions.paddingSizeLarge;
    final double sectionTitleSpacing = widget.compactSpacing
        ? Dimensions.paddingSizeExtraSmall
        : Dimensions.paddingSizeSmall;
    String areaNameTitle = widget.isSender
        ? 'اسم منطقة الاستلام'
        : 'اسم منطقة التسليم';
    String areaNameLabel = widget.isSender
        ? 'اسم منطقة الاستلام'
        : 'اسم منطقة التسليم';
    String secondaryAreaNameTitle = widget.isSender
        ? 'اسم منطقة التسليم'
        : 'اسم منطقة الاستلام';
    String secondaryAreaNameLabel = widget.isSender
        ? 'اسم منطقة التسليم'
        : 'اسم منطقة الاستلام';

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

              Widget formContent = SizedBox(
                width: Dimensions.webMaxWidth,
                child: Padding(
                  padding: const EdgeInsets.all(0),
                  child: Column(
                    children: [
                      SizedBox(
                        height: widget.compactSpacing
                            ? 0
                            : Dimensions.paddingSizeSmall,
                      ),

                      widget.showLocationSection
                          ? Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                              ),
                              padding: EdgeInsets.all(sectionPadding),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        widget.isSender ? "from".tr : "to".tr,
                                        // ? 'pickup_location'.tr
                                        // : 'delivery_location'.tr,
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

                                                      if (widget.isSender) {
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
                                                  if (widget.isSender) {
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
                                          widget.isSender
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
                                        if (widget.isSender) {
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
                                      items: widget.isSender
                                          ? senderAddressList
                                          : receiverAddressList,
                                      child:
                                          (widget.isSender
                                              ? parcelController
                                                        .senderAddressIndex !=
                                                    null
                                              : parcelController
                                                        .receiverAddressIndex !=
                                                    null)
                                          ? AddressWidget(
                                              address: widget.isSender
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
                                  SizedBox(height: sectionSpacing),

                                  widget.showAreaNameField
                                      ? Row(
                                          children: [
                                            Expanded(
                                              child: CustomTextField(
                                                titleText: areaNameTitle,
                                                labelText: areaNameLabel,
                                                inputType: TextInputType.text,
                                                focusNode: areaNameNode,
                                                nextFocus: locationNode,
                                                controller:
                                                    widget.areaNameController,
                                              ),
                                            ),
                                          ],
                                        )
                                      : const SizedBox(),
                                  SizedBox(
                                    height: widget.showAreaNameField
                                        ? sectionSpacing
                                        : 0,
                                  ),

                                  widget.showDetailedLocationField
                                      ? Row(
                                          children: [
                                            Expanded(
                                              child: CustomTextField(
                                                titleText:
                                                    'detailed_location'.tr,
                                                labelText:
                                                    'detailed_location'.tr,
                                                inputType:
                                                    TextInputType.streetAddress,
                                                focusNode: locationNode,
                                                nextFocus: productTypeNode,
                                                controller:
                                                    widget.locationController,
                                              ),
                                            ),
                                          ],
                                        )
                                      : const SizedBox(),
                                ],
                              ),
                            )
                          : const SizedBox(),

                      const SizedBox(height: Dimensions.paddingSizeExtraSmall),

                      (!widget.showLocationSection && widget.showAreaNameField)
                          ? Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                              ),
                              padding: EdgeInsets.all(sectionPadding),
                              child: Column(
                                children: [
                                  CustomTextField(
                                    titleText: areaNameTitle,
                                    labelText: areaNameLabel,
                                    inputType: TextInputType.text,
                                    focusNode: areaNameNode,
                                    nextFocus:
                                        widget.secondaryAreaNameController !=
                                            null
                                        ? secondaryAreaNameNode
                                        : nameNode,
                                    controller: widget.areaNameController,
                                  ),
                                  widget.secondaryAreaNameController != null
                                      ? SizedBox(height: sectionSpacing)
                                      : const SizedBox(),
                                  widget.secondaryAreaNameController != null
                                      ? CustomTextField(
                                          titleText: secondaryAreaNameTitle,
                                          labelText: secondaryAreaNameLabel,
                                          inputType: TextInputType.text,
                                          focusNode: secondaryAreaNameNode,
                                          nextFocus: nameNode,
                                          controller: widget
                                              .secondaryAreaNameController!,
                                        )
                                      : const SizedBox(),
                                ],
                              ),
                            )
                          : const SizedBox(),

                      (!widget.showLocationSection && widget.showAreaNameField)
                          ? const SizedBox(
                              height: Dimensions.paddingSizeExtraSmall,
                            )
                          : const SizedBox(),

                      widget.showProductInfoSection &&
                              widget.productTypeController != null &&
                              widget.productPriceController != null
                          ? Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                              ),
                              padding: EdgeInsets.all(sectionPadding),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(height: sectionTitleSpacing),

                                  Text(
                                    'product_information'.tr,
                                    style: robotoMedium,
                                  ),
                                  SizedBox(height: sectionTitleSpacing),

                                  CustomTextField(
                                    labelText: 'product_type'.tr,
                                    titleText: 'product_type'.tr,
                                    inputType: TextInputType.name,
                                    focusNode: productTypeNode,
                                    nextFocus: productPriceNode,
                                    controller: widget.productTypeController,
                                  ),
                                  SizedBox(height: sectionSpacing),

                                  CustomTextField(
                                    titleText: 'product_price'.tr,
                                    labelText: 'product_price'.tr,
                                    controller: widget.productPriceController,
                                    inputType: TextInputType.number,
                                    focusNode: productPriceNode,
                                    nextFocus: nameNode,
                                    inputAction: TextInputAction.done,
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox(),

                      SizedBox(height: sectionTitleSpacing),

                      widget.showContactInfoSection
                          ? Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                              ),
                              padding: EdgeInsets.all(sectionPadding),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(height: sectionTitleSpacing),

                                  Text(
                                    'receiver_information'.tr,
                                    style: robotoMedium,
                                  ),
                                  SizedBox(height: sectionTitleSpacing),

                                  CustomTextField(
                                    labelText: 'receiver_name'.tr,
                                    titleText: 'receiver_name'.tr,
                                    inputType: TextInputType.name,
                                    focusNode: nameNode,
                                    nextFocus: phoneNode,
                                    controller: widget.nameController,
                                  ),
                                  SizedBox(height: sectionSpacing),

                                  CustomTextField(
                                    titleText: 'receiver_phone_number'.tr,
                                    labelText: 'receiver_phone_number'.tr,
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
                                            widget.isSender,
                                          );
                                        },
                                    countryDialCode:
                                        countryDialCode ?? _countryCode,
                                  ),
                                  SizedBox(
                                    height: AuthHelper.isGuestLoggedIn()
                                        ? sectionSpacing
                                        : 0,
                                  ),

                                  AuthHelper.isGuestLoggedIn()
                                      ? CustomTextField(
                                          titleText: 'receiver_email'.tr,
                                          labelText: 'receiver_email'.tr,
                                          controller:
                                              widget.guestEmailController,
                                          inputType: TextInputType.emailAddress,
                                          focusNode: guestEmailNode,
                                          prefixImage: Images.mail,
                                          inputAction: TextInputAction.done,
                                        )
                                      : const SizedBox(),

                                  SizedBox(height: sectionTitleSpacing),
                                ],
                              ),
                            )
                          : const SizedBox(),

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
              );

              Widget content = widget.useFooterView
                  ? Center(child: FooterView(child: formContent))
                  : Center(child: formContent);

              return widget.enableInternalScroll
                  ? SingleChildScrollView(
                      controller: ScrollController(),
                      child: content,
                    )
                  : content;
            },
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    areaNameNode.dispose();
    secondaryAreaNameNode.dispose();
    guestEmailNode.dispose();
    productTypeNode.dispose();
    productPriceNode.dispose();
    locationNode.dispose();
    nameNode.dispose();
    phoneNode.dispose();
    super.dispose();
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
