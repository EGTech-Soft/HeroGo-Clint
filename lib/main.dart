import 'dart:async';
import 'dart:ui';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:tayer/features/auth/controllers/auth_controller.dart';
import 'package:tayer/features/cart/controllers/cart_controller.dart';
import 'package:tayer/features/language/controllers/language_controller.dart';
import 'package:tayer/features/splash/controllers/splash_controller.dart';
import 'package:tayer/common/controllers/theme_controller.dart';
import 'package:tayer/features/favourite/controllers/favourite_controller.dart';
import 'package:tayer/features/notification/domain/models/notification_body_model.dart';
import 'package:tayer/firebase_options.dart';
import 'package:tayer/helper/address_helper.dart';
import 'package:tayer/helper/auth_helper.dart';
import 'package:tayer/helper/notification_helper.dart';
import 'package:tayer/helper/responsive_helper.dart';
import 'package:tayer/helper/route_helper.dart';
import 'package:tayer/theme/dark_theme.dart';
import 'package:tayer/theme/light_theme.dart';
import 'package:tayer/util/app_constants.dart';
import 'package:tayer/util/messages.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:tayer/features/home/widgets/cookies_view.dart';
import 'package:url_strategy/url_strategy.dart';
import 'helper/get_di.dart' as di;

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge, // enable edge to edge
  );

  setPathUrlStrategy();

  Map<String, Map<String, String>> languages = await di.init();

  final Future<NotificationBodyModel?> mobileServices =
      _initializeMobileServices();
  NotificationBodyModel? body;
  if (GetPlatform.isWeb) {
    try {
      body = await mobileServices.timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  if (ResponsiveHelper.isWeb()) {
    await FacebookAuth.instance.webAndDesktopInitialize(
      appId: "380903914182154",
      cookie: true,
      xfbml: true,
      version: "v15.0",
    );
  }
  handleError();

  runApp(MyApp(languages: languages, body: body));

  if (body == null) {
    unawaited(
      mobileServices
          .then((NotificationBodyModel? lateBody) async {
            if (lateBody == null) return;
            await Future<void>.delayed(const Duration(milliseconds: 800));
            NotificationHelper.routeNotification(lateBody);
          })
          .catchError((Object _) => null),
    );
  }
}

Future<NotificationBodyModel?> _initializeMobileServices() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FlutterError.onError = (errorDetails) {
    FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  if (!GetPlatform.isMobile) return null;

  FirebaseMessaging.onBackgroundMessage(myBackgroundMessageHandler);
  await NotificationHelper.initialize(flutterLocalNotificationsPlugin);
  final RemoteMessage? remoteMessage = await FirebaseMessaging.instance
      .getInitialMessage();
  return remoteMessage == null
      ? null
      : NotificationHelper.convertNotification(remoteMessage.data);
}

class MyApp extends StatefulWidget {
  final Map<String, Map<String, String>>? languages;
  final NotificationBodyModel? body;
  const MyApp({super.key, required this.languages, required this.body});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();

    _route();
  }

  void _route() async {
    if (!GetPlatform.isWeb) {
      return;
    }

    await Get.find<SplashController>().initSharedData();
    if (AddressHelper.getUserAddressFromSharedPref() != null &&
        AddressHelper.getUserAddressFromSharedPref()!.zoneIds == null) {
      Get.find<AuthController>().clearSharedAddress();
    }

    if (!AuthHelper.isLoggedIn() &&
        !AuthHelper.isGuestLoggedIn() /*&& !ResponsiveHelper.isDesktop(Get.context!)*/ ) {
      await Get.find<AuthController>().guestLogin();
    }

    if ((AuthHelper.isLoggedIn() || AuthHelper.isGuestLoggedIn()) &&
        Get.find<SplashController>().cacheModule != null) {
      Get.find<CartController>().getCartDataOnline();
    }

    Get.find<SplashController>()
        .getConfigData(loadLandingData: GetPlatform.isWeb)
        .then((bool isSuccess) async {
          if (isSuccess) {
            if (Get.find<AuthController>().isLoggedIn()) {
              Get.find<AuthController>().updateToken();
              if (Get.find<SplashController>().module != null) {
                await Get.find<FavouriteController>().getFavouriteList();
              }
            }
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ThemeController>(
      builder: (themeController) {
        return GetBuilder<LocalizationController>(
          builder: (localizeController) {
            return GetBuilder<SplashController>(
              builder: (splashController) {
                return (GetPlatform.isWeb &&
                        splashController.configModel == null)
                    ? const SizedBox()
                    : GetMaterialApp(
                        title: AppConstants.appName,
                        debugShowCheckedModeBanner: false,
                        navigatorKey: Get.key,
                        scrollBehavior: const MaterialScrollBehavior().copyWith(
                          dragDevices: {
                            PointerDeviceKind.mouse,
                            PointerDeviceKind.touch,
                          },
                        ),
                        theme: themeController.darkTheme ? dark() : light(),
                        locale: const Locale('ar', 'SA'),
                        translations: Messages(languages: widget.languages),
                        fallbackLocale: const Locale('ar', 'SA'),
                        initialRoute: GetPlatform.isWeb
                            ? RouteHelper.getInitialRoute()
                            : RouteHelper.getSplashRoute(widget.body),
                        getPages: RouteHelper.routes,
                        defaultTransition: Transition.topLevel,
                        transitionDuration: const Duration(milliseconds: 220),
                        builder: (BuildContext context, widget) {
                          return MediaQuery(
                            data: MediaQuery.of(
                              context,
                            ).copyWith(textScaler: const TextScaler.linear(1)),
                            child: Material(
                              child: Stack(
                                children: [
                                  widget!,

                                  GetBuilder<SplashController>(
                                    builder: (splashController) {
                                      if (!splashController.savedCookiesData &&
                                          !splashController
                                              .getAcceptCookiesStatus(
                                                splashController.configModel !=
                                                        null
                                                    ? splashController
                                                          .configModel!
                                                          .cookiesText!
                                                    : '',
                                              )) {
                                        return ResponsiveHelper.isWeb()
                                            ? const Align(
                                                alignment:
                                                    Alignment.bottomCenter,
                                                child: CookiesView(),
                                              )
                                            : const SizedBox();
                                      } else {
                                        return const SizedBox();
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
              },
            );
          },
        );
      },
    );
  }
}

void handleError() {
  FlutterError.onError = (FlutterErrorDetails details) {
    if (kDebugMode) {
      print("Caught an error in a widget: ${details.exceptionAsString()}");
    }
    FlutterError.presentError(details);
  };

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline_outlined, color: Colors.red, size: 34),
          const SizedBox(height: 10),

          const Text(
            'Oops! Something went wrong.',
            style: TextStyle(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),

          Text(
            '${details.exception}',
            style: const TextStyle(color: Colors.red),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  };
}
