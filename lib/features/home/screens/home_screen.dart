import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/rendering.dart';
import 'package:tayer/common/controllers/theme_controller.dart';
import 'package:tayer/features/banner/controllers/banner_controller.dart';
import 'package:tayer/features/brands/controllers/brands_controller.dart';
import 'package:tayer/features/home/controllers/advertisement_controller.dart';
import 'package:tayer/features/home/controllers/home_controller.dart';
import 'package:tayer/features/home/widgets/all_store_filter_widget.dart';
import 'package:tayer/features/home/widgets/cashback_logo_widget.dart';
import 'package:tayer/features/home/widgets/cashback_dialog_widget.dart';
import 'package:tayer/features/home/widgets/refer_bottom_sheet_widget.dart';
import 'package:tayer/features/item/controllers/campaign_controller.dart';
import 'package:tayer/features/category/controllers/category_controller.dart';
import 'package:tayer/features/coupon/controllers/coupon_controller.dart';
import 'package:tayer/features/flash_sale/controllers/flash_sale_controller.dart';
import 'package:tayer/features/language/controllers/language_controller.dart';
import 'package:tayer/features/location/controllers/location_controller.dart';
import 'package:tayer/features/notification/controllers/notification_controller.dart';
import 'package:tayer/features/item/controllers/item_controller.dart';
import 'package:tayer/features/store/controllers/store_controller.dart';
import 'package:tayer/features/splash/controllers/splash_controller.dart';
import 'package:tayer/features/profile/controllers/profile_controller.dart';
import 'package:tayer/features/address/controllers/address_controller.dart';
import 'package:tayer/features/home/screens/modules/food_home_screen.dart';
import 'package:tayer/features/home/screens/modules/grocery_home_screen.dart';
import 'package:tayer/features/home/screens/modules/pharmacy_home_screen.dart';
import 'package:tayer/features/home/screens/modules/shop_home_screen.dart';
import 'package:tayer/features/parcel/controllers/parcel_controller.dart';
import 'package:tayer/helper/address_helper.dart';
import 'package:tayer/helper/auth_helper.dart';
import 'package:tayer/helper/responsive_helper.dart';
import 'package:tayer/helper/route_helper.dart';
import 'package:tayer/util/app_constants.dart';
import 'package:tayer/util/dimensions.dart';
import 'package:tayer/util/images.dart';
import 'package:tayer/util/styles.dart';
import 'package:tayer/common/widgets/item_view.dart';
import 'package:tayer/common/widgets/menu_drawer.dart';
import 'package:tayer/common/widgets/paginated_list_view.dart';
import 'package:tayer/common/widgets/web_menu_bar.dart';
import 'package:tayer/features/home/screens/web_new_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tayer/features/home/widgets/module_view.dart';
import 'package:tayer/features/parcel/screens/parcel_category_screen.dart';
import 'package:tayer/features/cart/controllers/cart_controller.dart';
import 'package:tayer/api/api_client.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static Future<void>? _inFlightLoad;
  static String? _inFlightKey;

  static Future<void> loadData(bool reload, {bool fromModule = false}) {
    final address = AddressHelper.getUserAddressFromSharedPref();
    final String key = [
      Get.find<SplashController>().module?.id ?? 0,
      address?.zoneIds?.join(',') ?? '',
      address?.latitude ?? '',
      address?.longitude ?? '',
    ].join('|');
    if (_inFlightLoad != null && _inFlightKey == key) {
      return _inFlightLoad!;
    }

    final Future<void> load = _loadDataInternal(reload, fromModule: fromModule);
    _inFlightKey = key;
    _inFlightLoad = load;
    return load.whenComplete(() {
      if (identical(_inFlightLoad, load)) {
        _inFlightLoad = null;
        _inFlightKey = null;
      }
    });
  }

  static Future<void> _loadDataInternal(
    bool reload, {
    bool fromModule = false,
  }) async {
    // Zone, profile, notification and module metadata do not change when the
    // user switches between business modules. Reloading them on every tap was
    // producing duplicate HTTPS requests and keeping the whole page in a
    // loading state for several seconds.
    if (!fromModule) {
      unawaited(
        Get.find<LocationController>().syncZoneData(
          redirectIfUnavailable: false,
        ),
      );
      unawaited(Get.find<CartController>().getCartDataOnline());
      if (AuthHelper.isLoggedIn()) {
        unawaited(Get.find<ProfileController>().getUserInfo());
      }
    }
    Get.find<FlashSaleController>().setEmptyFlashSale(fromModule: fromModule);
    if (Get.find<SplashController>().module != null &&
        !Get.find<SplashController>()
            .configModel!
            .moduleConfig!
            .module!
            .isParcel!) {
      // One snapshot request primes the exact local endpoint caches used by
      // the existing controllers. On repeat opens this completes from local
      // storage, so the first useful frame does not wait for the network.
      // Give the aggregate endpoint one short chance to seed all caches. A
      // slow or older server must never hold the first frame hostage.
      await Get.find<ApiClient>().preloadHomeSnapshot().timeout(
        const Duration(milliseconds: 900),
        onTimeout: () => false,
      );

      // Above-the-fold content is the only work allowed on the critical path.
      await Future.wait<void>([
        Get.find<BannerController>().getBannerList(reload),
        Get.find<BannerController>().getPromotionalBannerList(reload),
        Get.find<ItemController>().getDiscountedItemList(reload, false, 'all'),
        Get.find<CategoryController>().getCategoryList(reload),
        Get.find<StoreController>().getPopularStoreList(reload, 'all', false),
      ]);

      if (Get.find<SplashController>().module!.moduleType.toString() ==
          AppConstants.grocery) {
        unawaited(Get.find<FlashSaleController>().getFlashSale(reload, false));
      }
      if (Get.find<SplashController>().module!.moduleType.toString() ==
          AppConstants.ecommerce) {
        unawaited(
          Get.find<ItemController>().getFeaturedCategoriesItemList(
            false,
            false,
          ),
        );
        unawaited(Get.find<FlashSaleController>().getFlashSale(reload, false));
        unawaited(Get.find<BrandsController>().getBrandList());
      }

      // Everything below the first viewport is deliberately loaded in small
      // batches after the first frame. This prevents the previous 15-request
      // burst from saturating PHP/MySQL on a one-core server.
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await _runBatch([
        () => Get.find<CampaignController>().getBasicCampaignList(reload),
        () => Get.find<CampaignController>().getItemCampaignList(reload),
        () =>
            Get.find<ItemController>().getPopularItemList(reload, 'all', false),
      ]);
      await _runBatch([
        () => Get.find<StoreController>().getLatestStoreList(
          reload,
          'all',
          false,
        ),
        () => Get.find<StoreController>().getTopOfferStoreList(reload, false),
        () => Get.find<ItemController>().getReviewedItemList(
          reload,
          'all',
          false,
        ),
      ]);
      await _runBatch([
        () => Get.find<ItemController>().getRecommendedItemList(
          reload,
          'all',
          false,
        ),
        () => Get.find<StoreController>().getStoreList(1, reload),
        () => Get.find<StoreController>().getRecommendedStoreList(),
      ]);
      unawaited(Get.find<AdvertisementController>().getAdvertisementList());
    }
    if (AuthHelper.isLoggedIn()) {
      Get.find<StoreController>().getVisitAgainStoreList(
        fromModule: fromModule,
      );
      if (!fromModule) {
        Get.find<NotificationController>().getNotificationList(reload);
        Get.find<CouponController>().getCouponList();
      }
    }
    if (!fromModule) {
      Get.find<SplashController>().getModules();
    }
    if (Get.find<SplashController>().module == null &&
        Get.find<SplashController>().configModel!.module == null) {
      Get.find<BannerController>().getFeaturedBanner();
      Get.find<StoreController>().getFeaturedStoreList();
      if (AuthHelper.isLoggedIn()) {
        Get.find<AddressController>().getAddressList();
      }
    }
    if (Get.find<SplashController>().module != null &&
        Get.find<SplashController>()
            .configModel!
            .moduleConfig!
            .module!
            .isParcel!) {
      Get.find<ParcelController>().getParcelCategoryList();
    }
    if (Get.find<SplashController>().module != null &&
        Get.find<SplashController>().module!.moduleType.toString() ==
            AppConstants.pharmacy) {
      Get.find<ItemController>().getBasicMedicine(reload, false);
      Get.find<StoreController>().getFeaturedStoreList();
      await Get.find<ItemController>().getCommonConditions(false);
      if (Get.find<ItemController>().commonConditions!.isNotEmpty) {
        Get.find<ItemController>().getConditionsWiseItem(
          Get.find<ItemController>().commonConditions![0].id!,
          false,
        );
      }
    }
  }

  static Future<void> _runBatch(
    List<Future<void> Function()> operations,
  ) async {
    await Future.wait<void>(operations.map((operation) => operation()));
  }

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  bool searchBgShow = false;
  final GlobalKey _headerKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    HomeScreen.loadData(false).then((value) {
      Get.find<SplashController>().getReferBottomSheetStatus();

      if ((Get.find<ProfileController>().userInfoModel?.isValidForDiscount ??
              false) &&
          Get.find<SplashController>().showReferBottomSheet) {
        _showReferBottomSheet();
      }
    });

    _scrollController.addListener(() {
      if (_scrollController.position.userScrollDirection ==
          ScrollDirection.reverse) {
        if (Get.find<HomeController>().showFavButton) {
          Get.find<HomeController>().changeFavVisibility();
          Future.delayed(
            const Duration(milliseconds: 800),
            () => Get.find<HomeController>().changeFavVisibility(),
          );
        }
      } else {
        if (Get.find<HomeController>().showFavButton) {
          Get.find<HomeController>().changeFavVisibility();
          Future.delayed(
            const Duration(milliseconds: 800),
            () => Get.find<HomeController>().changeFavVisibility(),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
    _scrollController.dispose();
  }

  void _showReferBottomSheet() {
    ResponsiveHelper.isDesktop(context)
        ? Get.dialog(
            Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  Dimensions.radiusExtraLarge,
                ),
              ),
              insetPadding: const EdgeInsets.all(22),
              clipBehavior: Clip.antiAliasWithSaveLayer,
              child: const ReferBottomSheetWidget(),
            ),
            useSafeArea: false,
          ).then(
            (value) =>
                Get.find<SplashController>().saveReferBottomSheetStatus(false),
          )
        : showModalBottomSheet(
            isScrollControlled: true,
            useRootNavigator: true,
            context: Get.context!,
            backgroundColor: Colors.white,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(Dimensions.radiusExtraLarge),
                topRight: Radius.circular(Dimensions.radiusExtraLarge),
              ),
            ),
            builder: (context) {
              return ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.8,
                ),
                child: const ReferBottomSheetWidget(),
              );
            },
          ).then(
            (value) =>
                Get.find<SplashController>().saveReferBottomSheetStatus(false),
          );
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<SplashController>(
      builder: (splashController) {
        bool showMobileModule =
            !ResponsiveHelper.isDesktop(context) &&
            splashController.module == null &&
            splashController.configModel!.module == null;
        bool isParcel =
            splashController.module != null &&
            splashController.configModel!.moduleConfig!.module!.isParcel!;
        bool isPharmacy =
            splashController.module != null &&
            splashController.module!.moduleType.toString() ==
                AppConstants.pharmacy;
        bool isFood =
            splashController.module != null &&
            splashController.module!.moduleType.toString() == AppConstants.food;
        bool isShop =
            splashController.module != null &&
            splashController.module!.moduleType.toString() ==
                AppConstants.ecommerce;
        bool isGrocery =
            splashController.module != null &&
            splashController.module!.moduleType.toString() ==
                AppConstants.grocery;

        return GetBuilder<HomeController>(
          builder: (homeController) {
            return Scaffold(
              appBar: ResponsiveHelper.isDesktop(context)
                  ? const WebMenuBar()
                  : null,
              endDrawer: const MenuDrawer(),
              endDrawerEnableOpenDragGesture: false,
              backgroundColor: Theme.of(context).colorScheme.surface,
              body: isParcel
                  ? const ParcelCategoryScreen()
                  : SafeArea(
                      child: SafeArea(
                        child: RefreshIndicator(
                          onRefresh: () async {
                            splashController.setRefreshing(true);
                            try {
                              if (Get.find<SplashController>().module != null) {
                                final List<Future<dynamic>>
                                refreshRequests = <Future<dynamic>>[
                                  Get.find<LocationController>().syncZoneData(),
                                  Get.find<BannerController>().getBannerList(
                                    true,
                                  ),
                                  Get.find<BannerController>()
                                      .getPromotionalBannerList(true),
                                  Get.find<ItemController>()
                                      .getDiscountedItemList(
                                        true,
                                        false,
                                        'all',
                                      ),
                                  Get.find<CategoryController>()
                                      .getCategoryList(true),
                                  Get.find<StoreController>()
                                      .getPopularStoreList(true, 'all', false),
                                  Get.find<CampaignController>()
                                      .getItemCampaignList(true),
                                  Get.find<CampaignController>()
                                      .getBasicCampaignList(true),
                                  Get.find<ItemController>().getPopularItemList(
                                    true,
                                    'all',
                                    false,
                                  ),
                                  Get.find<StoreController>()
                                      .getLatestStoreList(true, 'all', false),
                                  Get.find<StoreController>()
                                      .getTopOfferStoreList(true, false),
                                  Get.find<ItemController>()
                                      .getReviewedItemList(true, 'all', false),
                                  Get.find<StoreController>().getStoreList(
                                    1,
                                    true,
                                  ),
                                  Get.find<AdvertisementController>()
                                      .getAdvertisementList(),
                                ];
                                if (isGrocery || isShop) {
                                  refreshRequests.add(
                                    Get.find<FlashSaleController>()
                                        .getFlashSale(true, true),
                                  );
                                }
                                if (AuthHelper.isLoggedIn()) {
                                  refreshRequests.addAll(<Future<dynamic>>[
                                    Get.find<ProfileController>().getUserInfo(),
                                    Get.find<NotificationController>()
                                        .getNotificationList(true),
                                    Get.find<CouponController>()
                                        .getCouponList(),
                                  ]);
                                }
                                if (isPharmacy) {
                                  refreshRequests.addAll(<Future<dynamic>>[
                                    Get.find<ItemController>().getBasicMedicine(
                                      true,
                                      true,
                                    ),
                                    Get.find<ItemController>()
                                        .getCommonConditions(true),
                                  ]);
                                }
                                if (isShop) {
                                  refreshRequests.addAll(<Future<dynamic>>[
                                    Get.find<ItemController>()
                                        .getFeaturedCategoriesItemList(
                                          true,
                                          true,
                                        ),
                                    Get.find<BrandsController>().getBrandList(),
                                  ]);
                                }
                                await Future.wait(refreshRequests);
                              } else {
                                final List<Future<dynamic>> refreshRequests =
                                    <Future<dynamic>>[
                                      Get.find<BannerController>()
                                          .getFeaturedBanner(),
                                      Get.find<SplashController>().getModules(),
                                      Get.find<StoreController>()
                                          .getFeaturedStoreList(),
                                    ];
                                if (AuthHelper.isLoggedIn()) {
                                  refreshRequests.add(
                                    Get.find<AddressController>()
                                        .getAddressList(),
                                  );
                                }
                                await Future.wait(refreshRequests);
                              }
                            } finally {
                              splashController.setRefreshing(false);
                            }
                          },
                          child: ResponsiveHelper.isDesktop(context)
                              ? WebNewHomeScreen(
                                  scrollController: _scrollController,
                                )
                              : CustomScrollView(
                                  controller: _scrollController,
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  slivers: [
                                    /// App Bar
                                    SliverAppBar(
                                      floating: true,
                                      elevation: 0,
                                      automaticallyImplyLeading: false,
                                      surfaceTintColor: Theme.of(
                                        context,
                                      ).colorScheme.surface,
                                      backgroundColor:
                                          ResponsiveHelper.isDesktop(context)
                                          ? Colors.transparent
                                          : Theme.of(
                                              context,
                                            ).colorScheme.surface,
                                      title: Center(
                                        child: Container(
                                          width: Dimensions.webMaxWidth,
                                          height:
                                              Get.find<LocalizationController>()
                                                  .isLtr
                                              ? 60
                                              : 70,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.surface,
                                          child: Row(
                                            children: [
                                              (splashController.module !=
                                                          null &&
                                                      splashController
                                                              .configModel!
                                                              .module ==
                                                          null &&
                                                      splashController
                                                              .moduleList !=
                                                          null &&
                                                      splashController
                                                              .moduleList!
                                                              .length !=
                                                          1)
                                                  ? InkWell(
                                                      onTap: () {
                                                        splashController
                                                            .removeModule();
                                                        Get.find<
                                                              StoreController
                                                            >()
                                                            .resetStoreData();
                                                      },
                                                      child: Image.asset(
                                                        Images.moduleIcon,
                                                        height: 25,
                                                        width: 25,
                                                        color: Theme.of(context)
                                                            .textTheme
                                                            .bodyLarge!
                                                            .color,
                                                      ),
                                                    )
                                                  : const SizedBox(),
                                              SizedBox(
                                                width:
                                                    (splashController.module !=
                                                            null &&
                                                        splashController
                                                                .configModel!
                                                                .module ==
                                                            null &&
                                                        splashController
                                                                .moduleList !=
                                                            null &&
                                                        splashController
                                                                .moduleList!
                                                                .length !=
                                                            1)
                                                    ? Dimensions
                                                          .paddingSizeSmall
                                                    : 0,
                                              ),

                                              Expanded(
                                                child: InkWell(
                                                  onTap: () =>
                                                      Get.find<
                                                            LocationController
                                                          >()
                                                          .navigateToLocationScreen(
                                                            'home',
                                                          ),
                                                  child: Padding(
                                                    padding: EdgeInsets.symmetric(
                                                      vertical: Dimensions
                                                          .paddingSizeSmall,
                                                      horizontal:
                                                          ResponsiveHelper.isDesktop(
                                                            context,
                                                          )
                                                          ? Dimensions
                                                                .paddingSizeSmall
                                                          : 0,
                                                    ),
                                                    child: GetBuilder<LocationController>(
                                                      builder: (locationController) {
                                                        final savedAddress =
                                                            AddressHelper.getUserAddressFromSharedPref();
                                                        final String
                                                        addressType =
                                                            savedAddress
                                                                ?.addressType
                                                                ?.trim() ??
                                                            '';
                                                        final String
                                                        addressText =
                                                            savedAddress
                                                                ?.address
                                                                ?.trim() ??
                                                            '';
                                                        final String areaName =
                                                            savedAddress
                                                                ?.areaName
                                                                ?.trim() ??
                                                            '';
                                                        return Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              AuthHelper.isLoggedIn()
                                                                  ? (addressType
                                                                            .isNotEmpty
                                                                        ? addressType
                                                                              .tr
                                                                        : 'your_location'
                                                                              .tr)
                                                                  : 'your_location'
                                                                        .tr,
                                                              style: robotoMedium.copyWith(
                                                                color:
                                                                    Theme.of(
                                                                          context,
                                                                        )
                                                                        .textTheme
                                                                        .bodyLarge!
                                                                        .color,
                                                                fontSize: Dimensions
                                                                    .fontSizeDefault,
                                                              ),
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),

                                                            Row(
                                                              children: [
                                                                Flexible(
                                                                  child: Text(
                                                                    addressText
                                                                            .isNotEmpty
                                                                        ? addressText
                                                                        : areaName
                                                                              .isNotEmpty
                                                                        ? areaName
                                                                        : 'your_location'
                                                                              .tr,
                                                                    style: robotoRegular.copyWith(
                                                                      color: Theme.of(
                                                                        context,
                                                                      ).disabledColor,
                                                                      fontSize:
                                                                          Dimensions
                                                                              .fontSizeSmall,
                                                                    ),
                                                                    maxLines: 1,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                  ),
                                                                ),

                                                                Icon(
                                                                  Icons
                                                                      .expand_more,
                                                                  color: Theme.of(
                                                                    context,
                                                                  ).disabledColor,
                                                                  size: 18,
                                                                ),
                                                              ],
                                                            ),
                                                          ],
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              InkWell(
                                                child: GetBuilder<NotificationController>(
                                                  builder: (notificationController) {
                                                    return Stack(
                                                      children: [
                                                        Icon(
                                                          CupertinoIcons.bell,
                                                          size: 25,
                                                          color:
                                                              Theme.of(context)
                                                                  .textTheme
                                                                  .bodyLarge!
                                                                  .color,
                                                        ),
                                                        notificationController
                                                                .hasNotification
                                                            ? Positioned(
                                                                top: 0,
                                                                right: 0,
                                                                child: Container(
                                                                  height: 10,
                                                                  width: 10,
                                                                  decoration: BoxDecoration(
                                                                    color: Theme.of(
                                                                      context,
                                                                    ).primaryColor,
                                                                    shape: BoxShape
                                                                        .circle,
                                                                    border: Border.all(
                                                                      width: 1,
                                                                      color: Theme.of(
                                                                        context,
                                                                      ).cardColor,
                                                                    ),
                                                                  ),
                                                                ),
                                                              )
                                                            : const SizedBox(),
                                                      ],
                                                    );
                                                  },
                                                ),
                                                onTap: () => Get.toNamed(
                                                  RouteHelper.getNotificationRoute(),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      actions: const [SizedBox()],
                                    ),

                                    /// Search Button
                                    !showMobileModule
                                        ? SliverPersistentHeader(
                                            pinned: true,
                                            delegate: SliverDelegate(
                                              callback: (val) {},
                                              child: Center(
                                                child: Container(
                                                  height: 50,
                                                  width: Dimensions.webMaxWidth,
                                                  color: searchBgShow
                                                      ? Get.find<
                                                                  ThemeController
                                                                >()
                                                                .darkTheme
                                                            ? Theme.of(context)
                                                                  .colorScheme
                                                                  .surface
                                                            : Theme.of(
                                                                context,
                                                              ).cardColor
                                                      : null,
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: Dimensions
                                                            .paddingSizeSmall,
                                                      ),
                                                  child: InkWell(
                                                    onTap: () => Get.toNamed(
                                                      RouteHelper.getSearchRoute(),
                                                    ),
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: Dimensions
                                                                .paddingSizeSmall,
                                                          ),
                                                      margin:
                                                          const EdgeInsets.symmetric(
                                                            vertical: 3,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: Theme.of(
                                                          context,
                                                        ).cardColor,
                                                        border: Border.all(
                                                          color:
                                                              Theme.of(context)
                                                                  .primaryColor
                                                                  .withValues(
                                                                    alpha: 0.2,
                                                                  ),
                                                          width: 1,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              25,
                                                            ),
                                                        boxShadow: const [
                                                          BoxShadow(
                                                            color:
                                                                Colors.black12,
                                                            blurRadius: 5,
                                                            spreadRadius: 1,
                                                          ),
                                                        ],
                                                      ),
                                                      child: Row(
                                                        children: [
                                                          Icon(
                                                            CupertinoIcons
                                                                .search,
                                                            size: 25,
                                                            color: Theme.of(
                                                              context,
                                                            ).primaryColor,
                                                          ),
                                                          const SizedBox(
                                                            width: Dimensions
                                                                .paddingSizeExtraSmall,
                                                          ),
                                                          Expanded(
                                                            child: Text(
                                                              Get.find<
                                                                        SplashController
                                                                      >()
                                                                      .configModel!
                                                                      .moduleConfig!
                                                                      .module!
                                                                      .showRestaurantText!
                                                                  ? 'search_food_or_restaurant'
                                                                        .tr
                                                                  : 'search_item_or_store'
                                                                        .tr,
                                                              style: robotoRegular.copyWith(
                                                                fontSize: Dimensions
                                                                    .fontSizeSmall,
                                                                color: Theme.of(
                                                                  context,
                                                                ).hintColor,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                        : const SliverToBoxAdapter(),

                                    SliverToBoxAdapter(
                                      child: Center(
                                        child: SizedBox(
                                          width: Dimensions.webMaxWidth,
                                          child: !showMobileModule
                                              ? Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    isGrocery
                                                        ? const GroceryHomeScreen()
                                                        : isPharmacy
                                                        ? const PharmacyHomeScreen()
                                                        : isFood
                                                        ? const FoodHomeScreen()
                                                        : isShop
                                                        ? const ShopHomeScreen()
                                                        : const SizedBox(),
                                                  ],
                                                )
                                              : ModuleView(
                                                  splashController:
                                                      splashController,
                                                ),
                                        ),
                                      ),
                                    ),

                                    !showMobileModule
                                        ? SliverPersistentHeader(
                                            key: _headerKey,
                                            pinned: true,
                                            delegate: SliverDelegate(
                                              height: 85,
                                              callback: (val) {
                                                searchBgShow = val;
                                              },
                                              child:
                                                  const AllStoreFilterWidget(),
                                            ),
                                          )
                                        : const SliverToBoxAdapter(),

                                    SliverToBoxAdapter(
                                      child: !showMobileModule
                                          ? Center(
                                              child: GetBuilder<StoreController>(
                                                builder: (storeController) {
                                                  return Padding(
                                                    padding: EdgeInsets.only(
                                                      bottom:
                                                          ResponsiveHelper.isDesktop(
                                                            context,
                                                          )
                                                          ? 0
                                                          : 100,
                                                    ),
                                                    child: PaginatedListView(
                                                      scrollController:
                                                          _scrollController,
                                                      totalSize: storeController
                                                          .storeModel
                                                          ?.totalSize,
                                                      offset: storeController
                                                          .storeModel
                                                          ?.offset,
                                                      onPaginate:
                                                          (int? offset) async =>
                                                              await storeController
                                                                  .getStoreList(
                                                                    offset!,
                                                                    false,
                                                                  ),
                                                      itemView: ItemsView(
                                                        isStore: true,
                                                        items: null,
                                                        isFoodOrGrocery:
                                                            (isFood ||
                                                            isGrocery),
                                                        stores: storeController
                                                            .storeModel
                                                            ?.stores,
                                                        padding: EdgeInsets.symmetric(
                                                          horizontal:
                                                              ResponsiveHelper.isDesktop(
                                                                context,
                                                              )
                                                              ? Dimensions
                                                                    .paddingSizeExtraSmall
                                                              : Dimensions
                                                                    .paddingSizeSmall,
                                                          vertical:
                                                              ResponsiveHelper.isDesktop(
                                                                context,
                                                              )
                                                              ? Dimensions
                                                                    .paddingSizeExtraSmall
                                                              : Dimensions
                                                                    .paddingSizeDefault,
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                            )
                                          : const SizedBox(),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),

              floatingActionButton:
                  AuthHelper.isLoggedIn() &&
                      homeController.cashBackOfferList != null &&
                      homeController.cashBackOfferList!.isNotEmpty
                  ? homeController.showFavButton
                        ? Padding(
                            padding: EdgeInsets.only(
                              bottom: 50.0,
                              right: ResponsiveHelper.isDesktop(context)
                                  ? 50
                                  : 0,
                            ),
                            child: InkWell(
                              onTap: () =>
                                  Get.dialog(const CashBackDialogWidget()),
                              child: const CashBackLogoWidget(),
                            ),
                          )
                        : null
                  : null,
            );
          },
        );
      },
    );
  }
}

class SliverDelegate extends SliverPersistentHeaderDelegate {
  Widget child;
  double height;
  Function(bool isPinned)? callback;
  bool isPinned = false;

  SliverDelegate({required this.child, this.height = 50, this.callback});

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    isPinned = shrinkOffset == maxExtent /*|| shrinkOffset < maxExtent*/;
    callback!(isPinned);
    return child;
  }

  @override
  double get maxExtent => height;

  @override
  double get minExtent => height;

  @override
  bool shouldRebuild(SliverDelegate oldDelegate) {
    return oldDelegate.maxExtent != height ||
        oldDelegate.minExtent != height ||
        child != oldDelegate.child;
  }
}
