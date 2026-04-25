import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:tayer/features/splash/controllers/splash_controller.dart';
import 'package:tayer/features/profile/controllers/profile_controller.dart';
import 'package:tayer/features/address/controllers/address_controller.dart';
import 'package:tayer/features/address/domain/models/address_model.dart';
import 'package:tayer/features/parcel/controllers/parcel_controller.dart';
import 'package:tayer/features/parcel/domain/models/parcel_category_model.dart';
import 'package:tayer/features/auth/controllers/auth_controller.dart';
import 'package:tayer/helper/address_helper.dart';
import 'package:tayer/helper/auth_helper.dart';
import 'package:tayer/helper/custom_validator.dart';
import 'package:tayer/helper/responsive_helper.dart';
import 'package:tayer/helper/route_helper.dart';
import 'package:tayer/util/dimensions.dart';
import 'package:tayer/util/styles.dart';
import 'package:tayer/common/widgets/custom_app_bar.dart';
import 'package:tayer/common/widgets/custom_button.dart';
import 'package:tayer/common/widgets/custom_snackbar.dart';
import 'package:tayer/common/widgets/menu_drawer.dart';
import 'package:tayer/features/parcel/widgets/parcel_view_widget.dart';

class ParcelLocationScreen extends StatefulWidget {
  final ParcelCategoryModel category;
  const ParcelLocationScreen({super.key, required this.category});

  @override
  State<ParcelLocationScreen> createState() => _ParcelLocationScreenState();
}

class _ParcelLocationScreenState extends State<ParcelLocationScreen>
    with TickerProviderStateMixin {
  final TextEditingController _senderNameController = TextEditingController();
  final TextEditingController _senderPhoneController = TextEditingController();
  final TextEditingController _receiverNameController = TextEditingController();
  final TextEditingController _receiverPhoneController =
      TextEditingController();
  final TextEditingController _senderLocationController =
      TextEditingController();
  final TextEditingController _receiverLocationController =
      TextEditingController();
  final TextEditingController _guestSenderEmailController =
      TextEditingController();
  final TextEditingController _guestReceiverEmailController =
      TextEditingController();
  final TextEditingController _senderAreaNameController =
      TextEditingController();
  final TextEditingController _receiverAreaNameController =
      TextEditingController();
  final TextEditingController _senderProductTypeController =
      TextEditingController();
  final TextEditingController _senderProductPriceController =
      TextEditingController();
  final storage = GetStorage();

  TabController? _tabController;
  String? _countryDialCode;
  bool firstTime = true;

  @override
  void initState() {
    super.initState();
    initCall();
  }

  Future<void> initCall() async {
    _tabController = TabController(length: 2, initialIndex: 0, vsync: this);

    _countryDialCode =
        Get.find<AuthController>().getUserCountryCode().isNotEmpty
        ? Get.find<AuthController>().getUserCountryCode()
        : CountryCode.fromCountryCode(
            Get.find<SplashController>().configModel!.country!,
          ).dialCode;

    Get.find<ParcelController>().setPickupAddress(
      AddressHelper.getUserAddressFromSharedPref(),
      false,
    );
    Get.find<ParcelController>().setDestinationAddress(null, notify: false);
    Get.find<ParcelController>().setIsPickedUp(true, false);
    Get.find<ParcelController>().setIsSender(true, false);
    Get.find<ParcelController>().setSenderAddressIndex(0, canUpdate: false);
    Get.find<ParcelController>().setReceiverAddressIndex(
      null,
      canUpdate: false,
    );
    Get.find<ParcelController>().setCountryCode(_countryDialCode!, true);
    Get.find<ParcelController>().setCountryCode(_countryDialCode!, false);
    if (AuthHelper.isLoggedIn() &&
        Get.find<AddressController>().addressList == null) {
      Get.find<AddressController>().getAddressList();
    }
    if (AuthHelper.isLoggedIn()) {
      if (Get.find<ProfileController>().userInfoModel == null) {
        await Get.find<ProfileController>().getUserInfo();
        _senderNameController.text =
            Get.find<ProfileController>().userInfoModel != null
            ? '${Get.find<ProfileController>().userInfoModel!.fName!} ${Get.find<ProfileController>().userInfoModel!.lName!}'
            : '';
        _countryDialCode = await splitPhoneNumber(
          Get.find<ProfileController>().userInfoModel != null
              ? Get.find<ProfileController>().userInfoModel!.phone!
              : '',
          true,
        );
        _senderPhoneController.text = await splitPhoneNumber(
          Get.find<ProfileController>().userInfoModel != null
              ? Get.find<ProfileController>().userInfoModel!.phone!
              : '',
          false,
        );
      } else {
        _senderNameController.text =
            '${Get.find<ProfileController>().userInfoModel!.fName!} ${Get.find<ProfileController>().userInfoModel!.lName!}';
        _countryDialCode = await splitPhoneNumber(
          Get.find<ProfileController>().userInfoModel != null
              ? Get.find<ProfileController>().userInfoModel!.phone!
              : '',
          true,
        );
        _senderPhoneController.text = await splitPhoneNumber(
          Get.find<ProfileController>().userInfoModel != null
              ? Get.find<ProfileController>().userInfoModel!.phone!
              : '',
          false,
        );
      }

      // Load cached sender location data
      _loadCachedSenderData();

      Get.find<ParcelController>().setCountryCode(_countryDialCode!, true);
      Get.find<ParcelController>().setCountryCode(_countryDialCode!, false);
      setState(() {});
    }

    _tabController?.addListener(() {
      Get.find<ParcelController>().setIsPickedUp(
        _tabController!.index == 0,
        false,
      );
      Get.find<ParcelController>().setIsSender(
        _tabController!.index == 0,
        true,
      );
    });
  }

  void _loadCachedSenderData() {
    String? cachedAreaName = storage.read('sender_area_name');
    String? cachedLocation = storage.read('sender_location');

    if (cachedAreaName != null && cachedAreaName.isNotEmpty) {
      _senderAreaNameController.text = cachedAreaName;
    }

    if (cachedLocation != null && cachedLocation.isNotEmpty) {
      _senderLocationController.text = cachedLocation;
    }
  }

  // Add method to save cached data
  Future<void> _saveSenderData() async {
    await storage.write(
      'sender_area_name',
      _senderAreaNameController.text.trim(),
    );
    await storage.write(
      'sender_location',
      _senderLocationController.text.trim(),
    );
  }

  Future<String> splitPhoneNumber(String number, bool returnCountyCode) async {
    String code = '';
    String pNumber = '';
    try {
      PhoneNumber phoneNumber = PhoneNumber.parse(number);
      code = '+${phoneNumber.countryCode}';
      pNumber = phoneNumber.international.substring(_countryDialCode!.length);
    } catch (e) {
      debugPrint('number can\'t parse : $e');
    }
    if (returnCountyCode) {
      return code;
    } else {
      return pNumber;
    }
  }

  @override
  void dispose() {
    super.dispose();
    _senderNameController.dispose();
    _senderPhoneController.dispose();
    _receiverNameController.dispose();
    _receiverPhoneController.dispose();
    _senderLocationController.dispose();
    _receiverLocationController.dispose();
    _guestSenderEmailController.dispose();
    _guestReceiverEmailController.dispose();
    _tabController?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(title: 'parcel_location'.tr),
      endDrawer: const MenuDrawer(),
      endDrawerEnableOpenDragGesture: false,
      body: SafeArea(
        child: GetBuilder<ParcelController>(
          builder: (parcelController) {
            return Column(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Dimensions.paddingSizeSmall,
                          ),
                          width: Dimensions.webMaxWidth,
                          color: Theme.of(context).cardColor,
                          child: Column(
                            children: [
                              TabBar(
                                controller: _tabController,
                                labelColor: Theme.of(context).primaryColor,
                                unselectedLabelColor: Colors.black,
                                onTap: (int index) {
                                  if (index == 1) {
                                    _validateSender(parcelController);
                                  }
                                },
                                unselectedLabelStyle: robotoRegular.copyWith(
                                  color: Theme.of(context).disabledColor,
                                  fontSize: Dimensions.fontSizeSmall,
                                ),
                                labelStyle: robotoBold.copyWith(
                                  fontSize: Dimensions.fontSizeSmall,
                                  color: Theme.of(context).primaryColor,
                                ),
                                tabs: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: Dimensions.paddingSizeSmall,
                                    ),
                                    child: Text(
                                      'sender_info'.tr,
                                      style: robotoMedium.copyWith(
                                        fontSize: Dimensions.fontSizeLarge,
                                        color: parcelController.isSender
                                            ? Theme.of(context).primaryColor
                                            : Theme.of(
                                                context,
                                              ).textTheme.bodyMedium!.color,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'receiver_info'.tr,
                                    style: robotoMedium.copyWith(
                                      fontSize: Dimensions.fontSizeLarge,
                                      color: !parcelController.isSender
                                          ? Theme.of(context).primaryColor
                                          : Theme.of(
                                              context,
                                            ).textTheme.bodyMedium!.color,
                                    ),
                                  ),
                                ],
                              ),
                              // Container(height: 3, width: Dimensions.webMaxWidth, decoration: BoxDecoration(color: Theme.of(context).primaryColor))
                            ],
                          ),
                        ),
                      ),

                      Expanded(
                        child: TabBarView(
                          controller: _tabController,
                          physics: const NeverScrollableScrollPhysics(),
                          children: [
                            ParcelViewWidget(
                              isSender: true,
                              nameController: _senderNameController,
                              phoneController: _senderPhoneController,
                              bottomButton: _bottomButton(),
                              locationController: _senderLocationController,
                              areaNameController: _senderAreaNameController,
                              countryCode: parcelController.senderCountryCode,
                              guestEmailController: _guestSenderEmailController,
                              productTypeController:
                                  _senderProductTypeController,
                              productPriceController:
                                  _senderProductPriceController,
                            ),
                            ParcelViewWidget(
                              isSender: false,
                              nameController: _receiverNameController,
                              phoneController: _receiverPhoneController,
                              bottomButton: _bottomButton(),
                              locationController: _receiverLocationController,
                              areaNameController: _receiverAreaNameController,
                              countryCode: parcelController.receiverCountryCode,
                              guestEmailController:
                                  _guestReceiverEmailController,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                ResponsiveHelper.isDesktop(context)
                    ? const SizedBox()
                    : _bottomButton(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _bottomButton() {
    return GetBuilder<ParcelController>(
      builder: (parcelController) {
        return CustomButton(
          margin: ResponsiveHelper.isDesktop(context)
              ? null
              : const EdgeInsets.all(Dimensions.paddingSizeSmall),
          buttonText: parcelController.isSender
              ? 'continue'.tr
              : 'save_and_continue'.tr,
          onPressed: () async {
            if (_tabController!.index == 0) {
              _validateSender(parcelController);
            } else {
              String numberWithCountryCode =
                  '${parcelController.receiverCountryCode ?? ''}${_receiverPhoneController.text.trim()}';
              PhoneValid phoneValid = await CustomValidator.isPhoneValid(
                numberWithCountryCode,
              );
              numberWithCountryCode = phoneValid.phone;

              if (parcelController.destinationAddress == null) {
                showCustomSnackBar('select_destination_address'.tr);
              } else if (_receiverNameController.text.isEmpty) {
                showCustomSnackBar('enter_receiver_name'.tr);
              } else if (_receiverPhoneController.text.isEmpty) {
                showCustomSnackBar('enter_receiver_phone_number'.tr);
              } else if (!phoneValid.isValid) {
                showCustomSnackBar('invalid_phone_number'.tr);
              } else if (_receiverAreaNameController.text.isEmpty) {
                showCustomSnackBar('enter_area_name'.tr);
              } else if (_receiverLocationController.text.isEmpty) {
                showCustomSnackBar('enter_detailed_location'.tr);
              } else if (AuthHelper.isGuestLoggedIn() &&
                  _guestReceiverEmailController.text.isEmpty) {
                showCustomSnackBar('please_enter_receiver_email'.tr);
              } else {
                final bool isConfirmed = await _confirmSenderLocation(
                  location_name: parcelController.destinationAddress!.address!,
                );

                if (!isConfirmed) {
                  // user wants to edit location
                  return;
                }

                AddressModel destination = AddressModel(
                  address: parcelController.destinationAddress!.address,
                  additionalAddress:
                      parcelController.destinationAddress!.additionalAddress,
                  addressType: parcelController.destinationAddress!.addressType,
                  contactPersonName: _receiverNameController.text.trim(),
                  contactPersonNumber: numberWithCountryCode,
                  latitude: parcelController.destinationAddress!.latitude,
                  longitude: parcelController.destinationAddress!.longitude,
                  method: parcelController.destinationAddress!.method,
                  zoneId: parcelController.destinationAddress!.zoneId,
                  zoneIds: parcelController.destinationAddress!.zoneIds,
                  id: parcelController.destinationAddress!.id,
                  location: _receiverLocationController.text.trim(),
                  email: _guestReceiverEmailController.text.trim(),
                  zoneData: parcelController.destinationAddress!.zoneData,
                  areaName: _receiverAreaNameController.text.trim(),
                );

                parcelController.setDestinationAddress(destination);

                Get.toNamed(
                  RouteHelper.getParcelRequestRoute(
                    widget.category,
                    parcelController.pickupAddress!,
                    parcelController.destinationAddress!,
                  ),
                );
              }
            }
          },
        );
      },
    );
  }

  Future<void> _validateSender(ParcelController parcelController) async {
    String numberWithCountryCode =
        '${parcelController.senderCountryCode ?? ''}${_senderPhoneController.text.trim()}';
    PhoneValid phoneValid = await CustomValidator.isPhoneValid(
      numberWithCountryCode,
    );
    numberWithCountryCode = phoneValid.phone;
    // if price written in arabic numerals, convert it to english numerals
    _senderProductPriceController.text = CustomValidator.convertArabicNumber(
      _senderProductPriceController.text,
    );

    if (parcelController.pickupAddress == null) {
      showCustomSnackBar('select_pickup_address'.tr);
      _tabController!.animateTo(0);
    } else if (_senderNameController.text.isEmpty) {
      showCustomSnackBar('enter_sender_name'.tr);
      _tabController!.animateTo(0);
    } else if (_senderPhoneController.text.isEmpty) {
      showCustomSnackBar('enter_sender_phone_number'.tr);
      _tabController!.animateTo(0);
    } else if (!phoneValid.isValid) {
      showCustomSnackBar('invalid_phone_number'.tr);
      _tabController!.animateTo(0);
    } else if (AuthHelper.isGuestLoggedIn() &&
        _guestSenderEmailController.text.isEmpty) {
      showCustomSnackBar('please_enter_sender_email'.tr);
      _tabController!.animateTo(0);
    } else if (AuthHelper.isGuestLoggedIn() &&
        !CustomValidator.isEmailValid(
          _guestSenderEmailController.text.trim(),
        )) {
      showCustomSnackBar('enter_valid_email_address'.tr);
      _tabController!.animateTo(0);
    } else if (_senderProductTypeController.text.isEmpty) {
      showCustomSnackBar('enter_product_type'.tr);
      _tabController!.animateTo(0);
    } else if (_senderProductPriceController.text.isEmpty) {
      showCustomSnackBar('enter_product_price'.tr);
      _tabController!.animateTo(0);
    } else if (_senderProductPriceController.text.contains(
      RegExp(r'[A-Za-z]'),
    )) {
      showCustomSnackBar('product_price_must_be_number'.tr);
      _tabController!.animateTo(0);
    } else if (_senderAreaNameController.text.isEmpty) {
      showCustomSnackBar('enter_area_name'.tr);
      _tabController!.animateTo(0);
    } else if (_senderLocationController.text.isEmpty) {
      showCustomSnackBar('enter_detailed_location'.tr);
      _tabController!.animateTo(0);
    } else {
      final bool isConfirmed = await _confirmSenderLocation(
        location_name: parcelController.pickupAddress!.address!,
      );

      if (!isConfirmed) {
        // user wants to edit location
        return;
      }

      // Save sender data to cache BEFORE moving to next tab
      await _saveSenderData();

      AddressModel pickup = AddressModel(
        address: parcelController.pickupAddress!.address,
        additionalAddress: parcelController.pickupAddress!.additionalAddress,
        addressType: parcelController.pickupAddress!.addressType,
        contactPersonName: _senderNameController.text.trim(),
        contactPersonNumber: numberWithCountryCode,
        latitude: parcelController.pickupAddress!.latitude,
        longitude: parcelController.pickupAddress!.longitude,
        method: parcelController.pickupAddress!.method,
        zoneId: parcelController.pickupAddress!.zoneId,
        id: parcelController.pickupAddress!.id,
        zoneIds: parcelController.pickupAddress!.zoneIds,
        location: _senderLocationController.text.trim(),
        email: _guestSenderEmailController.text.trim(),
        zoneData: parcelController.pickupAddress!.zoneData,
        productType: _senderProductTypeController.text.trim(),
        productPrice: _senderProductPriceController.text.trim(),
        areaName: _senderAreaNameController.text.trim(),
      );

      parcelController.setPickupAddress(pickup, true);
      _tabController!.animateTo(1);
    }
  }

  Future<bool> _confirmSenderLocation({required String location_name}) async {
    bool confirmed = false;

    await Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          'confirm_pickup_location'.tr,
          style: robotoBold,
          textAlign: TextAlign.start,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('pickup_location_confirmation_desc'.tr, style: robotoRegular),
            const SizedBox(height: Dimensions.paddingSizeSmall),

            Row(
              children: [
                const Icon(Icons.location_on, size: 18),
                const SizedBox(width: 6),
                Expanded(child: Text(location_name, style: robotoMedium)),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              confirmed = false;
              Get.back();
            },
            child: Text('edit'.tr),
          ),
          ElevatedButton(
            onPressed: () {
              confirmed = true;
              Get.back();
            },
            child: Text('confirm'.tr),
          ),
        ],
      ),
      barrierDismissible: false,
    );

    return confirmed;
  }
}
