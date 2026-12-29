import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

Future<void>? _adsInit;

/// Initializes the Google Mobile Ads SDK once; later callers share the same future.
Future<void> initAds() => _adsInit ??= _initialize();

Future<void> _initialize() async {
  try {
    // Set up AdMob request configuration with test devices to prevent invalid traffic bans
    final requestConfiguration = RequestConfiguration(
      testDeviceIds: [
        "33BE2250B7D69D358ACF75E4D0F4D373", // Example Android Emulator ID
      ],
    );
    await MobileAds.instance.updateRequestConfiguration(requestConfiguration);
    await MobileAds.instance.initialize();
  } catch (e) {
    debugPrint('AdMob init failed: $e');
  }
}
