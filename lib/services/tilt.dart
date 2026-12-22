import 'package:flutter/services.dart';

import 'storage.dart';

/// Converts raw accelerometer axes (device coordinates, portrait-natural)
/// into a horizontal tilt where positive means "move right" on screen.
class Tilt {
  static int _landSign = 1;

  static double raw(double ax, double ay, {required bool landscape}) {
    if (!landscape) return -ax;
    // In landscape the phone's x axis points up or down depending on which
    // side is rotated; the sign of gravity on x tells us which.
    if (ax > 3) _landSign = 1;
    if (ax < -3) _landSign = -1;
    return _landSign * ay;
  }

  /// Normalised input in -1..1 using the user's sensitivity, calibration
  /// and inversion settings.
  static double input(double ax, double ay, {required bool landscape}) {
    final offset = landscape ? Store.tiltOffsetLand : Store.tiltOffset;
    var t = (raw(ax, ay, landscape: landscape) - offset) * Store.sensitivity / 4.0;
    if (Store.invertTilt) t = -t;
    if (t.abs() < 0.06) t = 0;
    return t.clamp(-1.0, 1.0);
  }

  static void calibrate(double ax, double ay, {required bool landscape}) {
    final v = raw(ax, ay, landscape: landscape);
    if (landscape) {
      Store.tiltOffsetLand = v;
    } else {
      Store.tiltOffset = v;
    }
  }
}

enum OrientationPref { landscape, portrait, auto }

const kOrientationName = {
  OrientationPref.landscape: 'Orizzontale',
  OrientationPref.portrait: 'Verticale',
  OrientationPref.auto: 'Automatico',
};

Future<void> applyOrientation([OrientationPref? pref]) {
  return SystemChrome.setPreferredOrientations(switch (pref ?? Store.orientation) {
    OrientationPref.landscape => [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight],
    OrientationPref.portrait => [DeviceOrientation.portraitUp],
    OrientationPref.auto => [
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
  });
}
