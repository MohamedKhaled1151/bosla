import 'package:flutter/material.dart';

abstract final class AppRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double large = 32;
  static const double full = 999;

  static final BorderRadius buttonRadius = BorderRadius.circular(lg);

  static final BorderRadius inputRadius = BorderRadius.circular(lg);

  static final BorderRadius cardRadius = BorderRadius.circular(xl);

  static final BorderRadius dialogRadius = BorderRadius.circular(xxl);

  static final BorderRadius chipRadius = BorderRadius.circular(full);

  static const BorderRadius bottomSheetRadius = BorderRadius.vertical(
    top: Radius.circular(large),
  );
}
