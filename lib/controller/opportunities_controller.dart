import 'package:delivery/core/class/status_request.dart';
import 'package:delivery/core/functions/handling_data_controller.dart';
import 'package:delivery/core/services/local_storage.dart';
import 'package:delivery/data/datasource/remote/opportunities_data.dart';
import 'package:get/get.dart';
import 'package:delivery/core/functions/custom_snackbar.dart';

class OpportunitiesController extends GetxController {
  OpportunitiesData opportunitiesData = OpportunitiesData(Get.find());
  List data = [];
  StatusRequest statusRequest = StatusRequest.none;

  Future<void> getData() async {
    data.clear();
    statusRequest = StatusRequest.loading;
    update();
    dynamic response = await opportunitiesData.getOpportunities();
    statusRequest = handlingData(response);
    if (StatusRequest.success == statusRequest) {
      if (response is Map && response['data'] is List) {
        data.addAll(response['data']);
      } else if (response is List) {
        data.addAll(response);
      } else {
        statusRequest = StatusRequest.failure;
      }
    }
    update();
  }

  Future<void> acceptOpportunity(String id) async {
    statusRequest = StatusRequest.loading;
    update();
    String deliveryId = (LocalStorage.getUserId() ?? '').toString();
    dynamic response = await opportunitiesData.acceptOpportunity(id, deliveryId);
    statusRequest = handlingData(response);
    if (StatusRequest.success == statusRequest) {
      if (response is Map && (response['status'] == "success" || response['success'] == true)) {
        CustomSnackBar.success(
          "alert".tr,
          "تم قبول الفرصة بنجاح",
        );
        getData(); 
      } else {
        CustomSnackBar.error(
          "alert".tr,
          response['message'] ?? "Error accepting opportunity".tr,
        );
        statusRequest = StatusRequest.failure;
      }
    } else {
      CustomSnackBar.error(
        "alert".tr,
        "Network error".tr,
      );
    }
    update();
  }

  @override
  void onInit() {
    getData();
    super.onInit();
  }
}