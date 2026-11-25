import 'package:delivery/core/class/crud.dart';
import 'package:delivery/core/services/local_storage.dart';
import 'package:delivery/data/datasource/remote/linkapi.dart';

class OpportunitiesData {
  Crud crud;
  OpportunitiesData(this.crud);

  Future<Object> getOpportunities() async {
    final userId = LocalStorage.getUserId();
    final url = userId != null && userId > 0
        ? "${AppLink.opportunities}?deliveryId=$userId"
        : AppLink.opportunities;
    var response = await crud.getData(url);
    return response.fold((l) => l, (r) => r);
  }

  Future<Object> acceptOpportunity(String opportunityId, String deliveryId) async {
    var response = await crud.postData(
      "${AppLink.acceptOpportunity}/$opportunityId/accept",
      {
        "deliveryId": deliveryId,
      },
    );
    return response.fold((l) => l, (r) => r);
  }
}