import 'package:flutter/foundation.dart';
import 'package:tayer/api/api_client.dart';
import 'package:tayer/features/favourite/controllers/favourite_controller.dart';
import 'package:tayer/features/auth/controllers/auth_controller.dart';
import 'package:tayer/helper/route_helper.dart';
import 'package:tayer/common/widgets/custom_snackbar.dart';
import 'package:get/get.dart';

class ApiChecker {
  static bool _handlingUnauthorized = false;

  static void checkApi(Response response, {bool getXSnackBar = false}) {
    if (response.statusCode == 401) {
      _handleUnauthorized(response);
    } else {
      if (response.statusText != 'The guest id field is required.') {
        showCustomSnackBar(response.statusText, getXSnackBar: getXSnackBar);
      }
    }
  }

  static Future<void> _handleUnauthorized(Response response) async {
    final ApiClient apiClient = Get.find<ApiClient>();

    // A request made with the guest token or with a previous access token may
    // complete after a successful login. Logging out for that stale response
    // caused the visible sign-in -> home -> sign-in loop.
    if (!apiClient.isUnauthorizedForCurrentSession(response)) {
      if (kDebugMode) {
        debugPrint('Ignoring a stale or unauthenticated 401 response');
      }
      return;
    }
    if (_handlingUnauthorized) {
      return;
    }

    _handlingUnauthorized = true;
    try {
      // Recheck after entering the single-flight section in case another login
      // changed the token while several failed requests were completing.
      if (!apiClient.isUnauthorizedForCurrentSession(response)) {
        return;
      }
      await Get.find<AuthController>().clearSharedData(removeToken: false);

      // A login request may have completed while the old session was being
      // cleared. Never redirect over a newer authenticated session.
      if (apiClient.token != null && apiClient.token!.trim().isNotEmpty) {
        return;
      }
      Get.find<FavouriteController>().removeFavourite();
      Get.offAllNamed(RouteHelper.getSignInRoute(RouteHelper.splash));
    } finally {
      _handlingUnauthorized = false;
    }
  }
}
