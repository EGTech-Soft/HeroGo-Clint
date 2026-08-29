import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:tayer/common/widgets/demo_reset_dialog_widget.dart';
import 'package:tayer/features/chat/controllers/chat_controller.dart';
import 'package:tayer/features/chat/enums/user_type_enum.dart';
import 'package:tayer/features/notification/controllers/notification_controller.dart';
import 'package:tayer/features/notification/domain/models/notification_body_model.dart';
import 'package:tayer/features/order/controllers/order_controller.dart';
import 'package:tayer/helper/auth_helper.dart';
import 'package:tayer/helper/route_helper.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:tayer/util/app_constants.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:tayer/features/dashboard/screens/dashboard_screen.dart';
import 'package:tayer/features/notification/widgets/notifiation_popup_dialog_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationHelper {
  static const String _handledNotificationsKey =
      'handled_remote_notification_ids_v1';
  static const Duration _duplicateRetention = Duration(days: 7);
  static const int _maxHandledNotifications = 100;
  static final Set<String> _notificationsBeingHandled = <String>{};

  static Future<void> initialize(
    FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin,
  ) async {
    var androidInitialize = const AndroidInitializationSettings(
      'notification_icon',
    );
    var iOSInitialize = const DarwinInitializationSettings();
    var initializationsSettings = InitializationSettings(
      android: androidInitialize,
      iOS: iOSInitialize,
    );
    flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()!
        .requestNotificationsPermission();
    flutterLocalNotificationsPlugin.initialize(
      initializationsSettings,
      onDidReceiveNotificationResponse: (NotificationResponse load) async {
        try {
          if (load.payload!.isNotEmpty) {
            NotificationBodyModel payload = NotificationBodyModel.fromJson(
              jsonDecode(load.payload!),
            );

            final Map<NotificationType, Function> notificationActions = {
              NotificationType.order: () {
                _openOrderNotification(payload);
              },
              NotificationType.block: () => Get.toNamed(
                RouteHelper.getSignInRoute(RouteHelper.notification),
              ),
              NotificationType.unblock: () => Get.toNamed(
                RouteHelper.getSignInRoute(RouteHelper.notification),
              ),
              NotificationType.message: () => Get.toNamed(
                RouteHelper.getChatRoute(
                  notificationBody: payload,
                  conversationID: payload.conversationId,
                  fromNotification: true,
                ),
              ),
              NotificationType.otp: () => null,
              NotificationType.add_fund: () => Get.toNamed(
                RouteHelper.getWalletRoute(fromNotification: true),
              ),
              NotificationType.referral_earn: () => Get.toNamed(
                RouteHelper.getWalletRoute(fromNotification: true),
              ),
              NotificationType.cashback: () => Get.toNamed(
                RouteHelper.getWalletRoute(fromNotification: true),
              ),
              NotificationType.loyalty_point: () => Get.toNamed(
                RouteHelper.getLoyaltyRoute(fromNotification: true),
              ),
              NotificationType.general: () => Get.toNamed(
                RouteHelper.getNotificationRoute(fromNotification: true),
              ),
            };

            notificationActions[payload.notificationType]?.call();
          }
        } catch (_) {}
        return;
      },
    );

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      if (await _isDuplicateNotification(message)) {
        if (kDebugMode) {
          print('Duplicate notification ignored: ${_notificationKey(message)}');
        }
        return;
      }

      if (kDebugMode) {
        print("onMessage: ${message.data['type']}/${message.data}");
      }
      if (message.data['type'] == 'demo_reset') {
        Get.dialog(const DemoResetDialogWidget(), barrierDismissible: false);
      }
      if (message.data['type'] == 'message' &&
          Get.currentRoute.startsWith(RouteHelper.messages)) {
        if (AuthHelper.isLoggedIn()) {
          Get.find<ChatController>().getConversationList(1);
          if (Get.find<ChatController>().messageModel!.conversation!.id
                  .toString() ==
              message.data['conversation_id'].toString()) {
            Get.find<ChatController>().getMessages(
              1,
              NotificationBodyModel(
                notificationType: NotificationType.message,
                adminId: message.data['sender_type'] == UserType.admin.name
                    ? 0
                    : null,
                restaurantId:
                    message.data['sender_type'] == UserType.vendor.name
                    ? 0
                    : null,
                deliverymanId:
                    message.data['sender_type'] == UserType.delivery_man.name
                    ? 0
                    : null,
              ),
              null,
              int.parse(message.data['conversation_id'].toString()),
            );
          } else {
            NotificationHelper.showNotification(
              message,
              flutterLocalNotificationsPlugin,
            );
          }
        }
      } else if (message.data['type'] == 'message' &&
          Get.currentRoute.startsWith(RouteHelper.conversation)) {
        if (AuthHelper.isLoggedIn()) {
          Get.find<ChatController>().getConversationList(1);
        }
        NotificationHelper.showNotification(
          message,
          flutterLocalNotificationsPlugin,
        );
      } else if (message.data['type'] == 'demo_reset') {
      } else {
        NotificationHelper.showNotification(
          message,
          flutterLocalNotificationsPlugin,
        );
        if (AuthHelper.isLoggedIn()) {
          Get.find<OrderController>().getRunningOrders(1);
          Get.find<OrderController>().getHistoryOrders(1);
          Get.find<NotificationController>().getNotificationList(true);
        }
      }

      Map<String, String> payloadData = {
        'title': '${message.data['title']}',
        'body': '${message.data['body']}',
        'order_id': '${message.data['order_id']}',
        'image': '${message.data['image']}',
        'type': '${message.data['type']}',
      };

      PayloadModel payload = PayloadModel.fromJson(payloadData);

      if (kIsWeb) {
        showDialog(
          context: Get.context!,
          builder: (context) =>
              Center(child: NotificationPopUpDialogWidget(payload)),
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      if (kDebugMode) {
        print("onOpenApp: ${message.data}");
      }
      try {
        if (message.data.isNotEmpty) {
          NotificationBodyModel notificationBody = convertNotification(
            message.data,
          );

          final Map<NotificationType, Function> notificationActions = {
            NotificationType.order: () =>
                _openOrderNotification(notificationBody),
            NotificationType.block: () => Get.toNamed(
              RouteHelper.getSignInRoute(RouteHelper.notification),
            ),
            NotificationType.unblock: () => Get.toNamed(
              RouteHelper.getSignInRoute(RouteHelper.notification),
            ),
            NotificationType.message: () => Get.toNamed(
              RouteHelper.getChatRoute(
                notificationBody: notificationBody,
                conversationID: notificationBody.conversationId,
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
            NotificationType.loyalty_point: () => Get.toNamed(
              RouteHelper.getLoyaltyRoute(fromNotification: true),
            ),
            NotificationType.general: () => Get.toNamed(
              RouteHelper.getNotificationRoute(fromNotification: true),
            ),
          };

          notificationActions[notificationBody.notificationType]?.call();
        }
      } catch (_) {}
    });
  }

  static Future<void> showNotification(
    RemoteMessage message,
    FlutterLocalNotificationsPlugin fln,
  ) async {
    if (!GetPlatform.isIOS) {
      String? title;
      String? body;
      String? orderID;
      String? image;
      NotificationBodyModel notificationBody = convertNotification(
        message.data,
      );

      title = message.data['title'];
      body = message.data['body'];
      orderID = message.data['order_id']?.toString();
      image =
          (message.data['image'] != null && message.data['image'].isNotEmpty)
          ? message.data['image'].startsWith('http')
                ? message.data['image']
                : '${AppConstants.baseUrl}/storage/app/public/notification/${message.data['image']}'
          : null;

      if (image != null && image.isNotEmpty) {
        try {
          await showBigPictureNotificationHiddenLargeIcon(
            title,
            body,
            orderID,
            notificationBody,
            image,
            fln,
          );
        } catch (e) {
          await showBigTextNotification(
            title,
            body!,
            orderID,
            notificationBody,
            fln,
          );
        }
      } else {
        await showBigTextNotification(
          title,
          body!,
          orderID,
          notificationBody,
          fln,
        );
      }
    }
  }

  static Future<bool> _isDuplicateNotification(RemoteMessage message) async {
    final String? key = _notificationKey(message);
    if (key == null || key.isEmpty) {
      return false;
    }

    if (!_notificationsBeingHandled.add(key)) {
      return true;
    }

    try {
      final SharedPreferences preferences = Get.find<SharedPreferences>();
      final DateTime now = DateTime.now().toUtc();
      final Map<String, dynamic> stored = _readHandledNotifications(
        preferences.getString(_handledNotificationsKey),
      );

      stored.removeWhere((String _, dynamic timestamp) {
        final DateTime? handledAt = DateTime.tryParse(timestamp.toString());
        return handledAt == null ||
            now.difference(handledAt) > _duplicateRetention;
      });

      if (stored.containsKey(key)) {
        return true;
      }

      stored[key] = now.toIso8601String();
      if (stored.length > _maxHandledNotifications) {
        final List<MapEntry<String, dynamic>> ordered = stored.entries.toList()
          ..sort(
            (MapEntry<String, dynamic> a, MapEntry<String, dynamic> b) =>
                a.value.toString().compareTo(b.value.toString()),
          );
        for (final MapEntry<String, dynamic> entry in ordered.take(
          stored.length - _maxHandledNotifications,
        )) {
          stored.remove(entry.key);
        }
      }

      await preferences.setString(_handledNotificationsKey, jsonEncode(stored));
      return false;
    } catch (_) {
      // Notification delivery must continue if local persistence is unavailable.
      return false;
    } finally {
      _notificationsBeingHandled.remove(key);
    }
  }

  static Map<String, dynamic> _readHandledNotifications(String? raw) {
    if (raw == null || raw.isEmpty) {
      return <String, dynamic>{};
    }

    try {
      final dynamic decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  static String? _notificationKey(RemoteMessage message) {
    final String serverId = message.data['notification_id']?.toString() ?? '';
    if (serverId.isNotEmpty) {
      return 'server:$serverId';
    }

    final String type = message.data['type']?.toString() ?? '';
    final String orderId = message.data['order_id']?.toString() ?? '';
    if (type == 'order_status' && orderId.isNotEmpty) {
      final String statusOrBody =
          message.data['order_status']?.toString().isNotEmpty == true
          ? message.data['order_status'].toString()
          : message.data['body']?.toString() ?? '';
      return 'legacy-order:$orderId:$statusOrBody';
    }

    final String firebaseMessageId = message.messageId ?? '';
    return firebaseMessageId.isEmpty ? null : 'firebase:$firebaseMessageId';
  }

  static Future<void> showTextNotification(
    String title,
    String body,
    String orderID,
    NotificationBodyModel? notificationBody,
    FlutterLocalNotificationsPlugin fln,
  ) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'مستر طاير',
          AppConstants.appName,
          playSound: true,
          importance: Importance.max,
          priority: Priority.max,
          sound: RawResourceAndroidNotificationSound('notification'),
        );
    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );
    await fln.show(
      0,
      title,
      body,
      platformChannelSpecifics,
      payload: notificationBody != null
          ? jsonEncode(notificationBody.toJson())
          : null,
    );
  }

  static Future<void> showBigTextNotification(
    String? title,
    String body,
    String? orderID,
    NotificationBodyModel? notificationBody,
    FlutterLocalNotificationsPlugin fln,
  ) async {
    BigTextStyleInformation bigTextStyleInformation = BigTextStyleInformation(
      body,
      htmlFormatBigText: true,
      contentTitle: title,
      htmlFormatContentTitle: true,
    );
    AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'ِapp_name',
          AppConstants.appName,
          importance: Importance.max,
          styleInformation: bigTextStyleInformation,
          priority: Priority.max,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('notification'),
        );
    NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );
    await fln.show(
      0,
      title,
      body,
      platformChannelSpecifics,
      payload: notificationBody != null
          ? jsonEncode(notificationBody.toJson())
          : null,
    );
  }

  static Future<void> showBigPictureNotificationHiddenLargeIcon(
    String? title,
    String? body,
    String? orderID,
    NotificationBodyModel? notificationBody,
    String image,
    FlutterLocalNotificationsPlugin fln,
  ) async {
    final String largeIconPath = await _downloadAndSaveFile(image, 'largeIcon');
    final String bigPicturePath = await _downloadAndSaveFile(
      image,
      'bigPicture',
    );
    final BigPictureStyleInformation bigPictureStyleInformation =
        BigPictureStyleInformation(
          FilePathAndroidBitmap(bigPicturePath),
          hideExpandedLargeIcon: true,
          contentTitle: title,
          htmlFormatContentTitle: true,
          summaryText: body,
          htmlFormatSummaryText: true,
        );
    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'ِapp_name',
          AppConstants.appName,
          largeIcon: FilePathAndroidBitmap(largeIconPath),
          priority: Priority.max,
          playSound: true,
          styleInformation: bigPictureStyleInformation,
          importance: Importance.max,
          sound: const RawResourceAndroidNotificationSound('notification'),
        );
    final NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );
    await fln.show(
      0,
      title,
      body,
      platformChannelSpecifics,
      payload: notificationBody != null
          ? jsonEncode(notificationBody.toJson())
          : null,
    );
  }

  static Future<String> _downloadAndSaveFile(
    String url,
    String fileName,
  ) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final String filePath = '${directory.path}/$fileName';
    final http.Response response = await http.get(Uri.parse(url));
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }

  static NotificationBodyModel convertNotification(Map<String, dynamic> data) {
    final type = data['type'];

    switch (type) {
      case 'referral_code':
        return NotificationBodyModel(
          notificationType: NotificationType.general,
        );
      case 'referral_earn':
        return NotificationBodyModel(
          notificationType: NotificationType.referral_earn,
        );
      case 'cashback':
        return NotificationBodyModel(
          notificationType: NotificationType.cashback,
        );
      case 'loyalty_point':
        return NotificationBodyModel(
          notificationType: NotificationType.loyalty_point,
        );
      case 'otp':
        return NotificationBodyModel(notificationType: NotificationType.otp);
      case 'add_fund':
        return NotificationBodyModel(
          notificationType: NotificationType.add_fund,
        );
      case 'block':
        return NotificationBodyModel(notificationType: NotificationType.block);
      case 'unblock':
        return NotificationBodyModel(
          notificationType: NotificationType.unblock,
        );
      case 'order_status':
        return _handleOrderNotification(data);
      case 'message':
        return _handleMessageNotification(data);
      default:
        return NotificationBodyModel(
          notificationType: NotificationType.general,
        );
    }
  }

  static NotificationBodyModel _handleOrderNotification(
    Map<String, dynamic> data,
  ) {
    final orderId = data['order_id'];
    return NotificationBodyModel(
      orderId: int.tryParse(orderId?.toString() ?? ''),
      notificationType: NotificationType.order,
    );
  }

  static void _openOrderNotification(NotificationBodyModel payload) {
    if (AuthHelper.isGuestLoggedIn()) {
      Get.to(() => const DashboardScreen(pageIndex: 3, fromSplash: false));
      return;
    }

    final int? orderId = payload.orderId;
    if (orderId != null && orderId > 0) {
      Get.toNamed(
        RouteHelper.getOrderDetailsRoute(orderId, fromNotification: true),
      );
    } else {
      Get.toNamed(RouteHelper.getNotificationRoute(fromNotification: true));
    }
  }

  static void routeNotification(NotificationBodyModel payload) {
    final Map<NotificationType, void Function()> notificationActions = {
      NotificationType.order: () => _openOrderNotification(payload),
      NotificationType.block: () =>
          Get.offAllNamed(RouteHelper.getSignInRoute(RouteHelper.notification)),
      NotificationType.unblock: () =>
          Get.offAllNamed(RouteHelper.getSignInRoute(RouteHelper.notification)),
      NotificationType.message: () => Get.toNamed(
        RouteHelper.getChatRoute(
          notificationBody: payload,
          conversationID: payload.conversationId,
          fromNotification: true,
        ),
      ),
      NotificationType.otp: () {},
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
    notificationActions[payload.notificationType]?.call();
  }

  static NotificationBodyModel _handleMessageNotification(
    Map<String, dynamic> data,
  ) {
    final conversationId = data['conversation_id'];
    final senderType = data['sender_type'];

    return NotificationBodyModel(
      notificationType: NotificationType.message,
      deliverymanId: senderType == 'delivery_man' ? 0 : null,
      adminId: senderType == 'admin' ? 0 : null,
      restaurantId: senderType == 'vendor' ? 0 : null,
      conversationId: int.parse(conversationId.toString()),
    );
  }
}

@pragma('vm:entry-point')
Future<dynamic> myBackgroundMessageHandler(RemoteMessage message) async {
  if (kDebugMode) {
    print("onBackground: ${message.data}");
  }
}

class PayloadModel {
  PayloadModel({this.title, this.body, this.orderId, this.image, this.type});

  String? title;
  String? body;
  String? orderId;
  String? image;
  String? type;

  factory PayloadModel.fromRawJson(String str) =>
      PayloadModel.fromJson(json.decode(str));

  String toRawJson() => json.encode(toJson());

  factory PayloadModel.fromJson(Map<String, dynamic> json) => PayloadModel(
    title: json["title"],
    body: json["body"],
    orderId: json["order_id"],
    image: json["image"],
    type: json["type"],
  );

  Map<String, dynamic> toJson() => {
    "title": title,
    "body": body,
    "order_id": orderId,
    "image": image,
    "type": type,
  };
}
