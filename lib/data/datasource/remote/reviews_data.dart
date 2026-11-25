import '../../../core/class/crud.dart';
import 'linkapi.dart';

class ReviewsData {
  final Crud crud;
  ReviewsData(this.crud);

  Future<dynamic> getDriverReviews(int deliveryId) async {
    final response = await crud.getData("${AppLink.reviews}/$deliveryId/reviews");
    return response.fold((l) => l, (r) => r);
  }
}
