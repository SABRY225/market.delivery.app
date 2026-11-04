import 'package:delivery/routes.dart';
import 'package:get/get.dart';
import '../../core/class/status_request.dart';
import '../../core/functions/handling_data_controller.dart';
import '../../data/datasource/remote/order_data.dart';
import '../../core/class/crud.dart';
import '../../data/datasource/mock/MockOrderModel.dart';
import '../../core/functions/custom_snackbar.dart';

class OrderController extends GetxController {
  final OrderData orderData = OrderData(Crud());
  StatusRequest statusRequest = StatusRequest.none;
  List orders = [];
  int orderCounts = 0;

  Future<void> getData() async {
    statusRequest = StatusRequest.loading;
    update();

    dynamic response = await orderData.getData();
    statusRequest = handlingData(response);

    if (StatusRequest.success == statusRequest) {
      List? fetchedOrders;
      if (response is Map) {
        if (response['orders'] is List) {
          fetchedOrders = response['orders'];
        } else if (response['data'] is List) {
          fetchedOrders = response['data'];
        }
      } else if (response is List) {
        fetchedOrders = response;
      }

      if (fetchedOrders != null) {
        orders.clear();
        orders.addAll(fetchedOrders);
        _calculateActiveOrders();
      } else {
        statusRequest = StatusRequest.failure;
      }
    } else {
      CustomSnackBar.error("Error".tr, "Failed to retrieve updated data".tr);
    }
    update();
  }

  void _calculateActiveOrders() {
    orderCounts = 0;
    for (var order in orders) {
      if (order["status"] != "delivered" && order["status"] != "cancelled") {
        orderCounts += 1;
      }
    }
  }

  void goToOrderDetails(order){
     Get.toNamed(AppRoutes.detailesOrder, arguments: {
      "orderData": order,
    });
  }

  @override
  void onInit() {
    getData();
    super.onInit();
  }

  void loadTemporaryData() {
    statusRequest = StatusRequest.success;
    orders = MockOrderModel.sampleOrders.map((mockOrder) {
      return {
        "id": mockOrder.id,
        "type": "delivery",
        "total": mockOrder.price,
        "status": "New",
        "createdAt": "2026-05-22",
        "city": {"name": "Amman"},
        "items": [
          {"name": mockOrder.storeName},
        ],
      };
    }).toList();
    _calculateActiveOrders(); 
    update();
  }
}