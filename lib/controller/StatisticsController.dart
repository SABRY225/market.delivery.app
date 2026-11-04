import 'package:delivery/data/datasource/remote/StatisticsData.dart';
import 'package:get/get.dart';
import '../../core/class/status_request.dart';
import '../../core/functions/handling_data_controller.dart';
import '../../core/class/crud.dart';
import '../../core/functions/custom_snackbar.dart';

class StatisticsController extends GetxController {
  StatisticsData statisticsData = StatisticsData(Crud());
  StatusRequest statusRequest = StatusRequest.none;

  String totalCommission = "0";
  String orderCount = "0";
  List ordersLog = [];

  Future<void> getStatisticsData() async {
    statusRequest = StatusRequest.loading;
    update();

    dynamic response = await statisticsData.getStats();
    statusRequest = handlingData(response);

    if (StatusRequest.success == statusRequest) {
      if (response is Map) {
        if (response['data'] is List) {
          ordersLog = response['data'];
        } else if (response['ordersLog'] is List) {
          ordersLog = response['ordersLog'];
        } else if (response['orders'] is List) {
          ordersLog = response['orders'];
        } else {
          ordersLog = [];
        }

        totalCommission = (response['totalCommission'] ?? response['total_amount'] ?? response['total'] ?? "0").toString();
        orderCount = (response['orderCount'] ?? response['total_orders_count'] ?? ordersLog.length).toString();
      } else if (response is List) {
        ordersLog = response;
        orderCount = ordersLog.length.toString();
        totalCommission = "0";
      } else {
        statusRequest = StatusRequest.failure;
      }
    } else {
      CustomSnackBar.error("alert".tr, "Failed to retrieve updated data".tr);
    }
    update();
  }

  void loadTemporaryStatistics() {
    statusRequest = StatusRequest.success;
    totalCommission = "3326";
    orderCount = "2";
    ordersLog = [
      {
        "id": "ORD-9008",
        "customer": "Ahmed",
        "total": "1747.000",
        "commission": 1663,
        "date": "Mar 4, 2026",
        "time": "12:30 AM",
        "itemsCount": 0
      },
      {
        "id": "ORD-9007",
        "customer": "Ahmed",
        "total": "1768.000",
        "commission": 1663,
        "date": "Feb 21, 2026",
        "time": "10:42 PM",
        "itemsCount": 0
      }
    ];
    update();
  }

  @override
  void onInit() {
    getStatisticsData();
    super.onInit();
  }
}