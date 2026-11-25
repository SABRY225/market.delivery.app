import 'package:delivery/data/datasource/remote/StatisticsData.dart';
import 'package:get/get.dart';
import '../../core/class/status_request.dart';
import '../../core/functions/handling_data_controller.dart';
import '../../core/class/crud.dart';
import '../../core/functions/custom_snackbar.dart';

class StatisticsController extends GetxController {
  StatisticsData statisticsData = StatisticsData(Crud());
  StatusRequest statusRequest = StatusRequest.none;

  String totalCommission = "0";      // صافي الأرباح بعد خصم عمولة المنصة
  String grossCommission = "0";      // إجمالي أتعاب التوصيل قبل الخصم
  String platformCommission = "0";   // عمولة المنصة المخصومة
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

        double calculatedGross = 0.0;
        double calculatedPlatform = 0.0;
        double calculatedNet = 0.0;

        for (var i = 0; i < ordersLog.length; i++) {
          if (ordersLog[i] is Map) {
            final item = Map<String, dynamic>.from(ordersLog[i]);

            // Determine gross delivery earnings
            double gross = double.tryParse((item['grossEarnings'] ?? item['deliveryFee'] ?? item['commission'] ?? '0').toString()) ?? 0.0;
            
            // Determine platform commission (deduction)
            double platform = 0.0;
            if (item['platformCommission'] != null) {
              platform = double.tryParse(item['platformCommission'].toString()) ?? 0.0;
            } else {
              // Fallback: 10% platform fee
              platform = (gross * 0.10);
            }

            // Determine net commission
            double net = 0.0;
            if (item['netCommission'] != null) {
              net = double.tryParse(item['netCommission'].toString()) ?? 0.0;
            } else {
              net = gross - platform;
            }
            if (net < 0) net = 0;

            item['grossEarnings'] = gross.toStringAsFixed(2);
            item['platformCommission'] = platform.toStringAsFixed(2);
            item['netCommission'] = net.toStringAsFixed(2);
            item['commission'] = net.toStringAsFixed(2);
            ordersLog[i] = item;

            calculatedGross += gross;
            calculatedPlatform += platform;
            calculatedNet += net;
          }
        }

        grossCommission = (response['grossCommission'] ?? response['totalGross'] ?? calculatedGross.toStringAsFixed(2)).toString();
        platformCommission = (response['platformCommission'] ?? response['totalPlatformCommission'] ?? calculatedPlatform.toStringAsFixed(2)).toString();
        totalCommission = (response['totalCommission'] ?? response['netCommission'] ?? calculatedNet.toStringAsFixed(2)).toString();
        orderCount = (response['orderCount'] ?? response['total_orders_count'] ?? ordersLog.length).toString();
      } else if (response is List) {
        ordersLog = response;
        orderCount = ordersLog.length.toString();
        totalCommission = "0";
        grossCommission = "0";
        platformCommission = "0";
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
    grossCommission = "3326.00";
    platformCommission = "332.60";
    totalCommission = "2993.40"; // Net profit after 10% platform commission
    orderCount = "2";
    ordersLog = [
      {
        "id": "ORD-9008",
        "customer": "Ahmed",
        "total": "1747.000",
        "grossEarnings": "1663.00",
        "platformCommission": "166.30",
        "netCommission": "1496.70",
        "commission": "1496.70",
        "date": "Mar 4, 2026",
        "time": "12:30 AM",
        "itemsCount": 0
      },
      {
        "id": "ORD-9007",
        "customer": "Ahmed",
        "total": "1768.000",
        "grossEarnings": "1663.00",
        "platformCommission": "166.30",
        "netCommission": "1496.70",
        "commission": "1496.70",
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
