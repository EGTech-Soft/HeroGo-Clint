import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tayer/features/location/controllers/location_controller.dart';
import 'package:tayer/features/location/domain/models/zone_response_model.dart';
import 'package:tayer/helper/address_helper.dart';
import 'package:tayer/helper/responsive_helper.dart';
import 'package:tayer/util/dimensions.dart';
import 'package:tayer/util/images.dart';
import 'package:tayer/util/styles.dart';

class BadWeatherWidget extends StatelessWidget {
  final bool inParcel;
  const BadWeatherWidget({super.key, this.inParcel = false});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<LocationController>(
      builder: (_) {
        final address = AddressHelper.getUserAddressFromSharedPref();
        final List<ZoneData> zones = address?.zoneData ?? const <ZoneData>[];
        final int? selectedZoneId = address?.zoneId;

        ZoneData? selectedZone;
        for (final ZoneData zone in zones) {
          if (zone.id == selectedZoneId) {
            selectedZone = zone;
            break;
          }
        }

        final String message =
            selectedZone?.increaseDeliveryFeeMessage?.trim() ?? '';
        final bool showAlert =
            selectedZone?.increaseDeliveryFeeStatus == 1 && message.isNotEmpty;

        if (!showAlert) {
          return const SizedBox.shrink();
        }

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            color: Theme.of(context).primaryColor.withValues(alpha: 0.7),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: Dimensions.paddingSizeDefault,
            vertical: Dimensions.paddingSizeSmall,
          ),
          margin: EdgeInsets.symmetric(
            horizontal: ResponsiveHelper.isDesktop(context)
                ? 0
                : inParcel
                ? 0
                : Dimensions.paddingSizeDefault,
            vertical: Dimensions.paddingSizeLarge,
          ),
          child: Row(
            children: [
              Image.asset(Images.weather, height: 50, width: 50),
              const SizedBox(width: Dimensions.paddingSizeSmall),
              Expanded(
                child: Text(
                  message,
                  style: robotoMedium.copyWith(
                    fontSize: Dimensions.fontSizeDefault,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
