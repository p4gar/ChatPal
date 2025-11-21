import 'package:flutter/material.dart';

class AppTheme extends ChangeNotifier {
  double _baseFontSize = 16.0;

  double get baseFontSize => _baseFontSize;

  /// Set base font size and notify all listeners
  void setFontSize(double size) {
    if (_baseFontSize != size) {
      _baseFontSize = size;
      notifyListeners();
    }
  }

  /// Scaling factors for different text sizes (relative to base)
  double get headingFontSize => _baseFontSize + 12;
  double get titleFontSize => _baseFontSize + 2;
  double get bodyFontSize => _baseFontSize;
  double get smallFontSize => _baseFontSize - 2;
  double get extraSmallFontSize => _baseFontSize - 4;

  /// Convenience getters for TextStyle objects
  TextStyle get headingStyle => TextStyle(
        fontSize: headingFontSize,
        fontWeight: FontWeight.bold,
      );

  TextStyle get titleStyle => TextStyle(
        fontSize: titleFontSize,
        fontWeight: FontWeight.bold,
      );

  TextStyle get bodyStyle => TextStyle(
        fontSize: bodyFontSize,
      );

  TextStyle get smallStyle => TextStyle(
        fontSize: smallFontSize,
      );

  TextStyle get extraSmallStyle => TextStyle(
        fontSize: extraSmallFontSize,
      );
}
