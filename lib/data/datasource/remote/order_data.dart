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
}