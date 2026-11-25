import 'package:get/get.dart';
import '../core/class/status_request.dart';
import '../core/functions/handling_data_controller.dart';
import '../core/services/local_storage.dart';
import '../data/datasource/remote/reviews_data.dart';

class ReviewsController extends GetxController {
  StatusRequest statusRequest = StatusRequest.none;
  late ReviewsData reviewsData;

  double averageRating = 5.0;
  int totalReviews = 0;
  int positivePercentage = 100;
  Map<int, int> starCounts = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
  List<Map> allReviews = [];

  // Filter state: 0 = All, 5 = 5 stars, 4 = 4 stars, 3 = 3 stars, 1 = 1-2 stars, -1 = with comments only
  int selectedFilter = 0;

  @override
  void onInit() {
    super.onInit();
    reviewsData = ReviewsData(Get.find());
    fetchReviews();
  }

  void setFilter(int filter) {
    selectedFilter = filter;
    update();
  }

  List<Map> get filteredReviews {
    if (selectedFilter == 0) {
      return allReviews;
    } else if (selectedFilter == -1) {
      return allReviews.where((r) => (r["comment"] ?? "").toString().trim().isNotEmpty).toList();
    } else if (selectedFilter == 1) {
      return allReviews.where((r) {
        final val = int.tryParse(r["ratingValue"]?.toString() ?? "0") ?? 0;
        return val == 1 || val == 2;
      }).toList();
    } else {
      return allReviews.where((r) {
        final val = int.tryParse(r["ratingValue"]?.toString() ?? "0") ?? 0;
        return val == selectedFilter;
      }).toList();
    }
  }

  Future<void> fetchReviews({bool isSilent = false}) async {
    if (!isSilent) {
      statusRequest = StatusRequest.loading;
      update();
    }

    final int? deliveryId = LocalStorage.getUserId();
    if (deliveryId == null || deliveryId == 0) {
      statusRequest = StatusRequest.failure;
      update();
      return;
    }

    try {
      final dynamic response = await reviewsData.getDriverReviews(deliveryId);
      statusRequest = handlingData(response);

      if (statusRequest == StatusRequest.success && response is Map) {
        final data = response["data"];
        if (data is Map) {
          final stats = data["stats"] ?? {};
          averageRating = double.tryParse((stats["averageRating"] ?? 5.0).toString()) ?? 5.0;
          totalReviews = int.tryParse((stats["totalReviews"] ?? 0).toString()) ?? 0;
          positivePercentage = int.tryParse((stats["positivePercentage"] ?? 100).toString()) ?? 100;

          final sc = stats["starCounts"];
          if (sc is Map) {
            starCounts = {
              5: int.tryParse((sc["5"] ?? 0).toString()) ?? 0,
              4: int.tryParse((sc["4"] ?? 0).toString()) ?? 0,
              3: int.tryParse((sc["3"] ?? 0).toString()) ?? 0,
              2: int.tryParse((sc["2"] ?? 0).toString()) ?? 0,
              1: int.tryParse((sc["1"] ?? 0).toString()) ?? 0,
            };
          }

          final rawReviews = data["reviews"];
          if (rawReviews is List) {
            allReviews = List<Map>.from(rawReviews.whereType<Map>());
          } else {
            allReviews = [];
          }
        }
      } else {
        allReviews = [];
      }
    } catch (e) {
      print("Error fetching reviews: $e");
      statusRequest = StatusRequest.serverfailure;
    }

    update();
  }
}
