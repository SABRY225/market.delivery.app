import 'package:delivery/core/class/crud.dart';
import 'package:delivery/core/services/local_storage.dart';
import 'package:delivery/data/datasource/remote/linkapi.dart';

class InfoDeliveryData {
  final Crud crud;

  InfoDeliveryData(this.crud);

  Future<Object> getProfile() async {
    final userId = LocalStorage.getUserId();
    var response = await crud.getData("${AppLink.infoDelivery}/$userId");
    return response.fold((l) => l, (r) => r);
  }
}