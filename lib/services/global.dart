import 'package:flutter/widgets.dart';

class GlobalConfig {
  static String baseUrl = 'absensi.intipangan.com';
  static String pathUrl = '/api/';
  static String typeUrl = 'prod';
  static Color primaryColor = const Color(0xffeda926);
  static Color altColor = const Color(0xffe1ca5b);
  static String token = '';
  static Map user = {};
  static String fcmtoken = '';
  static bool isOnline = false;
  static double countNotification = 0;
  static int? countJobAssigment;
  // C:\Users\Rudi\AppData\Local\Android\Sdk\platform-tools
  // typeUrl => ['prod','local']
  // baseUrl => ['app.magicloundry.com','10.10.11.120:8080/magic_laundry/public']

  static unfocus(context) {
    FocusScopeNode currentFocus = FocusScope.of(context);
    if (!currentFocus.hasPrimaryFocus) {
      currentFocus.unfocus();
    }
  }
}

//build with version
// android: flutter build appbundle --build-name=[version] --build-number=[code]
// ios: flutter build ipa --build-name=[version] --build-number=[code]