import '../../../data/datasource/remote/linkapi.dart';
import '../../../core/class/crud.dart';
import '../../../core/services/local_storage.dart';

class OrderData {
  Crud crud;
  OrderData(this.crud);

  Future<Object> getData() async {
    final userId = LocalStorage.getUserId();
    var response = await crud.getData(
      "${AppLink.getOrders}/$userId/myorders",
    );
    return response.fold((l) => l, (r) => r);
  }

  Future<Object> updateOrderStatus({
    required dynamic orderId,
    required String status,
    String? dasc,
    String? pin,
  }) async {
    Map<String, dynamic> body = {
      "status": status,
      if (dasc != null && dasc.isNotEmpty) "dasc": dasc,
      if (pin != null && pin.isNotEmpty) "pin": pin,
    };
    var response = await crud.patchData(
      "${AppLink.changeOrderStatus}/$orderId/status-order",
      body,
    );
    return response.fold((l) => l, (r) => r);
  }
}
