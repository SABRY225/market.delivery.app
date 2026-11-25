import 'package:delivery/core/class/status_request.dart';
import 'package:delivery/core/functions/handling_data_controller.dart';
import 'package:delivery/core/services/local_storage.dart';
import 'package:delivery/data/datasource/remote/opportunities_data.dart';
import 'package:get/get.dart';
import 'package:delivery/core/functions/custom_snackbar.dart';

class OpportunitiesController extends GetxController {
  final OpportunitiesData opportunitiesData = OpportunitiesData(Get.find());
  List data = [];
  StatusRequest statusRequest = StatusRequest.none;
  int selectedTabIndex = 0; // 0: Available, 1: My Opportunities
  String? acceptingId;

  List get availableOpportunities =>
      data.where((o) => o is Map && o['is_assigned'] != true && o['status'] == 'open').toList();

  List get myOpportunities =>
      data.where((o) => o is Map && o['is_assigned'] == true).toList();

  List get currentList =>
      selectedTabIndex == 0 ? availableOpportunities : myOpportunities;

  void changeTab(int index) {
    selectedTabIndex = index;
    update();
  }

  Future<void> getData() async {
    statusRequest = StatusRequest.loading;
    update();

    dynamic response = await opportunitiesData.getOpportunities();
    statusRequest = handlingData(response);

    if (StatusRequest.success == statusRequest) {
      data.clear();
      if (response is Map && response['data'] is List) {
        data.addAll(response['data']);
      } else if (response is Map && response['opportunities'] is List) {
        data.addAll(response['opportunities']);
      } else if (response is List) {
        data.addAll(response);
      } else {
        statusRequest = StatusRequest.failure;
      }
    }
    update();
  }

  Future<void> acceptOpportunity(String id) async {
    acceptingId = id;
    update();

    final String deliveryId = (LocalStorage.getUserId() ?? '').toString();
    dynamic response = await opportunitiesData.acceptOpportunity(id, deliveryId);
    final requestStatus = handlingData(response);

    if (StatusRequest.success == requestStatus) {
      if (response is Map &&
          (response['status'] == "success" || response['success'] == true)) {
        CustomSnackBar.success(
          "success_title".tr,
          "opportunity_accepted_success".tr,
        );
        selectedTabIndex = 1; // الانتقال مباشرة إلى قائمة فرصي لمتابعة التقدم
        await getData();
      } else {
        CustomSnackBar.error(
          "alert".tr,
          (response is Map ? response['message'] : null) ??
              "Error accepting opportunity".tr,
        );
      }
    } else {
      CustomSnackBar.error(
        "alert".tr,
        "Network error".tr,
      );
    }

    acceptingId = null;
    update();
  }

  @override
  void onInit() {
    getData();
    super.onInit();
  }
}
