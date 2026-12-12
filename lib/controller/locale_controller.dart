import '../../../routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:delivery/core/services/local_storage.dart';

class LocaleController extends GetxController {
  Locale? initialLocale;

  static const String langKey = "lang";

  @override
  void onInit() {
    super.onInit();
    getSavedLocale();
  }

  void getSavedLocale() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    String? sharedPrefLang = prefs.getString(langKey);

    if (sharedPrefLang == "ar") {
      initialLocale = const Locale("ar");
    } else if (sharedPrefLang == "en") {
      initialLocale = const Locale("en");
    } else {
      initialLocale = Locale(Get.deviceLocale!.languageCode);
    }
    update();
  }

  void changeLang(String langCode) async {
    Locale locale = Locale(langCode);
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    await prefs.setString(langKey, langCode);

    Get.updateLocale(locale);

    if (LocalStorage.hasValidSession()) {
      Get.offAllNamed(
        LocalStorage.isFaceVerified() ? AppRoutes.home : AppRoutes.idscan,
      );
    } else {
      if (LocalStorage.getToken()?.isNotEmpty ?? false) {
        await LocalStorage.clearSession();
      }
      Get.offAllNamed(AppRoutes.login);
    }
  }

  Future<String> checkInitialRoute() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    String? lang = prefs.getString(langKey);
    if (lang == null) {
      return AppRoutes.language;
    }

    if (LocalStorage.hasValidSession()) {
      return LocalStorage.isFaceVerified() ? AppRoutes.home : AppRoutes.idscan;
    }
    if (LocalStorage.getToken()?.isNotEmpty ?? false) {
      await LocalStorage.clearSession();
    }
    return AppRoutes.login;
  }
}