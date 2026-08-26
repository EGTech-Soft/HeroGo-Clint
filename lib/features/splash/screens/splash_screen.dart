import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:tayer/features/auth/controllers/auth_controller.dart';
import 'package:tayer/features/cart/controllers/cart_controller.dart';
import 'package:tayer/features/location/controllers/location_controller.dart';
import 'package:tayer/features/splash/controllers/splash_controller.dart';
import 'package:tayer/features/favourite/controllers/favourite_controller.dart';
import 'package:tayer/features/notification/domain/models/notification_body_model.dart';
import 'package:tayer/helper/address_helper.dart';
import 'package:tayer/helper/auth_helper.dart';
import 'package:tayer/helper/route_helper.dart';
import 'package:tayer/util/app_constants.dart';
import 'package:tayer/common/widgets/no_internet_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SplashScreen extends StatefulWidget {
  final NotificationBodyModel? body;
  const SplashScreen({super.key, required this.body});

  @override
  SplashScreenState createState() => SplashScreenState();
}

class SplashScreenState extends State<SplashScreen> {
  bool _configFailed = false;
  final GlobalKey<ScaffoldState> _globalKey = GlobalKey();
  StreamSubscription<List<ConnectivityResult>>? _onConnectivityChanged;

  @override
  void initState() {
    super.initState();

    bool firstTime = true;
    _onConnectivityChanged = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> result,
    ) {
      bool isConnected =
          result.contains(ConnectivityResult.wifi) ||
          result.contains(ConnectivityResult.mobile);

      if (!firstTime) {
        isConnected
            ? ScaffoldMessenger.of(Get.context!).hideCurrentSnackBar()
            : const SizedBox();
        ScaffoldMessenger.of(Get.context!).showSnackBar(
          SnackBar(
            backgroundColor: isConnected ? Colors.green : Colors.red,
            duration: Duration(seconds: isConnected ? 3 : 6000),
            content: Text(
              isConnected ? 'connected'.tr : 'no_connection'.tr,
              textAlign: TextAlign.center,
            ),
          ),
        );
        if (isConnected) {
          _route();
        }
      }

      firstTime = false;
    });

    Get.find<SplashController>().initSharedData();
    if ((AuthHelper.getGuestId().isNotEmpty || AuthHelper.isLoggedIn()) &&
        Get.find<SplashController>().cacheModule != null) {
      Get.find<CartController>().getCartDataOnline();
    }
    _route();
  }

  @override
  void dispose() {
    super.dispose();

    _onConnectivityChanged?.cancel();
  }

  void _route() {
    if (mounted) {
      setState(() => _configFailed = false);
    }
    Get.find<SplashController>().getConfigData().then((isSuccess) {
      if (isSuccess) {
        () async {
          double? minimumVersion = _getMinimumVersion();
          bool isMaintenanceMode =
              Get.find<SplashController>().configModel!.maintenanceMode!;
          bool needsUpdate = AppConstants.appVersion < minimumVersion!;

          if (needsUpdate || isMaintenanceMode) {
            Get.offNamed(RouteHelper.getUpdateRoute(needsUpdate));
          } else {
            if (widget.body != null) {
              _forNotificationRouteProcess(widget.body);
            } else {
              _handleUserRouting();
            }
          }
        }();
      } else if (mounted) {
        setState(() => _configFailed = true);
      }
    });
  }

  double? _getMinimumVersion() {
    if (GetPlatform.isAndroid) {
      return Get.find<SplashController>().configModel!.appMinimumVersionAndroid;
    } else if (GetPlatform.isIOS) {
      return Get.find<SplashController>().configModel!.appMinimumVersionIos;
    }
    return 0;
  }

  void _forNotificationRouteProcess(NotificationBodyModel? notificationBody) {
    final notificationType = notificationBody?.notificationType;

    final Map<NotificationType, Function> notificationActions = {
      NotificationType.order: () => Get.toNamed(
        RouteHelper.getOrderDetailsRoute(
          widget.body!.orderId,
          fromNotification: true,
        ),
      ),
      NotificationType.block: () =>
          Get.offNamed(RouteHelper.getSignInRoute(RouteHelper.notification)),
      NotificationType.unblock: () =>
          Get.offNamed(RouteHelper.getSignInRoute(RouteHelper.notification)),
      NotificationType.message: () => Get.toNamed(
        RouteHelper.getChatRoute(
          notificationBody: widget.body,
          conversationID: widget.body!.conversationId,
          fromNotification: true,
        ),
      ),
      NotificationType.otp: () => null,
      NotificationType.add_fund: () =>
          Get.toNamed(RouteHelper.getWalletRoute(fromNotification: true)),
      NotificationType.referral_earn: () =>
          Get.toNamed(RouteHelper.getWalletRoute(fromNotification: true)),
      NotificationType.cashback: () =>
          Get.toNamed(RouteHelper.getWalletRoute(fromNotification: true)),
      NotificationType.loyalty_point: () =>
          Get.toNamed(RouteHelper.getLoyaltyRoute(fromNotification: true)),
      NotificationType.general: () =>
          Get.toNamed(RouteHelper.getNotificationRoute(fromNotification: true)),
    };

    notificationActions[notificationType]?.call();
  }

  Future<void> _forLoggedInUserRouteProcess() async {
    Get.find<AuthController>().updateToken();
    if (AddressHelper.getUserAddressFromSharedPref() != null) {
      if (Get.find<SplashController>().module != null) {
        // Favourites are not required to paint the home screen. Waiting for
        // this authenticated request kept users on the startup screen for a
        // full network timeout when the API was slow.
        unawaited(Get.find<FavouriteController>().getFavouriteList());
      }
      Get.offNamed(RouteHelper.getInitialRoute(fromSplash: true));
    } else {
      Get.find<LocationController>().navigateToLocationScreen(
        'splash',
        offNamed: true,
      );
    }
  }

  void _newlyRegisteredRouteProcess() {
    if (AppConstants.languages.length > 1) {
      Get.offNamed(RouteHelper.getLanguageRoute('splash'));
    } else {
      Get.offNamed(RouteHelper.getOnBoardingRoute());
    }
  }

  void _forGuestUserRouteProcess() {
    if (AddressHelper.getUserAddressFromSharedPref() != null) {
      Get.offNamed(RouteHelper.getInitialRoute(fromSplash: true));
    } else {
      Get.find<LocationController>().navigateToLocationScreen(
        'splash',
        offNamed: true,
      );
    }
  }

  Future<void> _handleUserRouting() async {
    if (AuthHelper.isLoggedIn()) {
      _forLoggedInUserRouteProcess();
    } else if (Get.find<SplashController>().showIntro() == true) {
      _newlyRegisteredRouteProcess();
    } else {
      Get.offNamed(RouteHelper.getSignInRoute(RouteHelper.splash));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (AddressHelper.getUserAddressFromSharedPref() != null &&
        AddressHelper.getUserAddressFromSharedPref()!.zoneIds == null) {
      Get.find<AuthController>().clearSharedAddress();
    }

    return Scaffold(
      key: _globalKey,
      body: GetBuilder<SplashController>(
        builder: (splashController) {
          return splashController.hasConnection
              ? _StartupShell(failed: _configFailed, onRetry: _route)
              : NoInternetScreen(child: SplashScreen(body: widget.body));
        },
      ),
    );
  }
}

class _StartupShell extends StatelessWidget {
  final bool failed;
  final VoidCallback onRetry;

  const _StartupShell({required this.failed, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final Color placeholder = Theme.of(
      context,
    ).disabledColor.withValues(alpha: 0.12);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: failed
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'connection_to_api_server_failed'.tr,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: onRetry, child: Text('retry'.tr)),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 18,
                    width: 190,
                    decoration: BoxDecoration(
                      color: placeholder,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    height: 150,
                    decoration: BoxDecoration(
                      color: placeholder,
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(
                      5,
                      (_) => Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: placeholder,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
