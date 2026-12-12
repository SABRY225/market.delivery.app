import 'dart:async';
import 'dart:convert';
import 'package:camera/camera.dart';
import 'package:delivery/data/datasource/remote/linkapi.dart';
import 'package:delivery/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:delivery/core/services/local_storage.dart';
import 'package:delivery/core/services/auth_service.dart';
import '../../../core/class/status_request.dart';
import '../core/functions/custom_snackbar.dart';

class FaceVerificationController extends GetxController {
  StatusRequest statusRequest = StatusRequest.none;

  CameraController? cameraController;
  bool isCameraInitialized = false;

  @override
  void onInit() {
    initFrontCamera();
    super.onInit();
  }

  Future<void> initFrontCamera() async {
    try {
      final cameras = await availableCameras();
      final frontCamera = cameras.firstWhere(
        (cam) => cam.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await cameraController!.initialize();
      isCameraInitialized = true;
      update();
    } catch (e) {
      CustomSnackBar.error('Error'.tr, 'Camera initialization error: $e');
    }
  }

  Future<void> processVerification() async {
    if (cameraController == null || !cameraController!.value.isInitialized) {
      CustomSnackBar.warning('Alert'.tr, 'Camera not ready yet'.tr);
      return;
    }

    if (statusRequest == StatusRequest.loading) return;

    statusRequest = StatusRequest.loading;
    update();
    var sessionExpired = false;

    try {
      final image = await cameraController!.takePicture();

      final request = http.MultipartRequest('POST', Uri.parse(AppLink.verifyHuman));
      final token = LocalStorage.getToken();
      if (token == null || token.isEmpty) {
        throw StateError('Authentication token is missing');
      }
      request.headers['Authorization'] = 'Bearer $token';

      request.files.add(
        await http.MultipartFile.fromPath('photo', image.path),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        statusRequest = StatusRequest.success;
        final data = jsonDecode(response.body);
        final bool isSuccess = data['success'] ?? false;
        final String message = data['message'] ?? 'Verified successfully'.tr;

        if (isSuccess) {
          final verifiedToken = data['token']?.toString() ?? '';
          final sessionExpiresAt = DateTime.tryParse(
            data['expiresAt']?.toString() ?? '',
          );
          final verifiedAt = DateTime.tryParse(
            data['verifiedAt']?.toString() ?? '',
          );
          if (verifiedToken.isEmpty ||
              sessionExpiresAt == null ||
              verifiedAt == null) {
            showResultDialog(
              title: 'Verification failed ❌'.tr,
              content: 'Check server connection and retry.'.tr,
              isSuccess: false,
            );
            return;
          }

          await LocalStorage.updateSession(
            token: verifiedToken,
            sessionExpiresAt: sessionExpiresAt,
          );
          await LocalStorage.setFaceVerified(true, verifiedAt: verifiedAt);
          Get.offAllNamed(AppRoutes.home);
          CustomSnackBar.success(
            'success_title'.tr,
            message,
          );
        } else {
          showResultDialog(
            title: 'Verification failed ❌'.tr,
            content: message,
            isSuccess: false,
          );
        }
      } else {
        if (response.statusCode == 401) {
          sessionExpired = true;
          await AuthService.logout();
          return;
        }
        statusRequest = StatusRequest.serverfailure;
        final errorData = jsonDecode(response.body);
        final String errorMessage = errorData['message'] ?? 'Could not process order'.tr;

        showResultDialog(
          title: 'Face not recognized'.tr,
          content: errorMessage,
          isSuccess: false,
        );
      }
    } catch (e) {
      statusRequest = StatusRequest.offlinefailure;
      showResultDialog(
        title: 'Connection error'.tr,
        content: 'Check server connection and retry.'.tr,
        isSuccess: false,
      );
    } finally {
      statusRequest = StatusRequest.none;
      if (!sessionExpired) update();
    }
  }

  void showResultDialog({
    required String title,
    required String content,
    required bool isSuccess,
  }) {
    Get.defaultDialog(
      title: title,
      content: Text(content, textAlign: TextAlign.center),
      barrierDismissible: false,
      confirm: TextButton(
        onPressed: () {
          Get.back();
        },
        child: const Text('OK'),
      ),
    );
  }

  @override
  void onClose() {
    cameraController?.dispose();
    super.onClose();
  }
}