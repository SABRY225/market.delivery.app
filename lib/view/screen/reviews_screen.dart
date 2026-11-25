import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controller/reviews_controller.dart';
import '../../core/class/status_request.dart';

class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key});

  static const Color primaryColor = Color(0xFF002AFF);
  static Color get textColor => Get.isDarkMode ? Colors.white : const Color(0xFF0F172A);
  static Color get subtitleColor => Get.isDarkMode ? Colors.white70 : const Color(0xFF64748B);
  static Color get cardColor => Get.isDarkMode ? const Color(0xFF1E293B) : Colors.white;
  static Color get backgroundColor => Get.theme.scaffoldBackgroundColor;

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ReviewsController());

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: cardColor,
        elevation: 0,
        centerTitle: true,
        foregroundColor: textColor,
        title: Text(
          "customer_reviews_title".tr,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: textColor,
          ),
        ),
      ),
      body: GetBuilder<ReviewsController>(
        builder: (controller) {
          if (controller.statusRequest == StatusRequest.loading) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
              ),
            );
          }

          return RefreshIndicator(
            color: primaryColor,
            backgroundColor: cardColor,
            onRefresh: () => controller.fetchReviews(isSilent: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              children: [
                // 1. Overall Rating Card
                _buildRatingSummaryCard(controller),

                const SizedBox(height: 16),

                // 2. Filter Tabs
                _buildFilterChips(controller),

                const SizedBox(height: 14),

                // 3. Reviews List or Empty State
                if (controller.filteredReviews.isEmpty)
                  _buildEmptyState(controller)
                else
                  ...controller.filteredReviews.map(
                    (review) => _buildReviewCard(review),
                  ),

                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRatingSummaryCard(ReviewsController controller) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Get.isDarkMode
                ? Colors.transparent
                : Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left: Average Score & Stars
              Expanded(
                flex: 4,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      controller.averageRating.toStringAsFixed(1),
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        color: textColor,
                        height: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final starIndex = index + 1;
                        final isFull = controller.averageRating >= starIndex;
                        final isHalf = !isFull && controller.averageRating >= starIndex - 0.5;

                        return Icon(
                          isFull
                              ? Icons.star_rounded
                              : (isHalf ? Icons.star_half_rounded : Icons.star_border_rounded),
                          color: const Color(0xFFF59E0B),
                          size: 19,
                        );
                      }),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "${controller.totalReviews} ${"total_reviews_count".tr}",
                      style: TextStyle(
                        fontSize: 12,
                        color: subtitleColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        "${controller.positivePercentage}% ${"satisfaction_rate".tr}",
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF059669),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                height: 100,
                width: 1,
                color: Get.isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0),
                margin: const EdgeInsets.symmetric(horizontal: 14),
              ),

              // Right: Star Progress Bars (5 down to 1)
              Expanded(
                flex: 5,
                child: Column(
                  children: [5, 4, 3, 2, 1].map((stars) {
                    final count = controller.starCounts[stars] ?? 0;
                    final ratio = controller.totalReviews > 0
                        ? (count / controller.totalReviews)
                        : 0.0;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2.5),
                      child: Row(
                        children: [
                          Text(
                            "$stars",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: subtitleColor,
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Icon(Icons.star_rounded, size: 13, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 6,
                                backgroundColor: Get.isDarkMode
                                    ? Colors.white10
                                    : const Color(0xFFF1F5F9),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  stars >= 4
                                      ? const Color(0xFFF59E0B)
                                      : (stars == 3 ? const Color(0xFFFBBF24) : Colors.redAccent),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 22,
                            child: Text(
                              "$count",
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                fontSize: 11,
                                color: subtitleColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(ReviewsController controller) {
    final filters = [
      {"id": 0, "label": "filter_all".tr, "count": controller.totalReviews},
      {
        "id": -1,
        "label": "filter_with_comments".tr,
        "count": controller.allReviews
            .where((r) => (r["comment"] ?? "").toString().trim().isNotEmpty)
            .length
      },
      {"id": 5, "label": "5 ⭐", "count": controller.starCounts[5] ?? 0},
      {"id": 4, "label": "4 ⭐", "count": controller.starCounts[4] ?? 0},
      {"id": 3, "label": "3 ⭐", "count": controller.starCounts[3] ?? 0},
      {
        "id": 1,
        "label": "1-2 ⭐",
        "count": (controller.starCounts[1] ?? 0) + (controller.starCounts[2] ?? 0)
      },
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: filters.map((item) {
          final int id = item["id"] as int;
          final String label = item["label"] as String;
          final int count = item["count"] as int;
          final bool isSelected = controller.selectedFilter == id;

          return Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: InkWell(
              onTap: () => controller.setFilter(id),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? primaryColor
                      : (Get.isDarkMode ? const Color(0xFF1E293B) : Colors.white),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? primaryColor
                        : (Get.isDarkMode ? Colors.white12 : const Color(0xFFE2E8F0)),
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: primaryColor.withOpacity(0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? Colors.white : textColor,
                      ),
                    ),
                    if (count > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withOpacity(0.2)
                              : (Get.isDarkMode ? Colors.white10 : const Color(0xFFF1F5F9)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          "$count",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : subtitleColor,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildReviewCard(Map review) {
    final int rating = int.tryParse((review["ratingValue"] ?? 5).toString()) ?? 5;
    final String comment = (review["comment"] ?? "").toString().trim();
    final String customerName = (review["customerName"] ?? "customer_label".tr).toString();
    final String type = (review["type"] ?? "order").toString();
    final bool isOrder = type == "order";
    final dynamic idVal = isOrder ? review["orderId"] : review["tripId"];
    final String createdAt = (review["createdAt"] ?? "").toString();

    String formattedDate = "";
    if (createdAt.isNotEmpty) {
      final dt = DateTime.tryParse(createdAt)?.toLocal();
      if (dt != null) {
        formattedDate = "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Get.isDarkMode
                ? Colors.transparent
                : Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Avatar + Name + Type Badge + Rating Stars
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: primaryColor.withOpacity(0.1),
                child: Text(
                  customerName.isNotEmpty ? customerName.characters.first.toUpperCase() : "U",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customerName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: textColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isOrder
                                ? const Color(0xFFFEF3C7)
                                : const Color(0xFFDBEAFE),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isOrder
                                ? "${"order".tr} #${idVal ?? ''}"
                                : "${"smart_transport_ride".tr} #${idVal ?? ''}",
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isOrder ? const Color(0xFF92400E) : const Color(0xFF1E40AF),
                            ),
                          ),
                        ),
                        if (formattedDate.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Text(
                            formattedDate,
                            style: TextStyle(
                              fontSize: 11,
                              color: subtitleColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              // Stars
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (index) {
                  return Icon(
                    index < rating ? Icons.star_rounded : Icons.star_border_rounded,
                    color: const Color(0xFFF59E0B),
                    size: 17,
                  );
                }),
              ),
            ],
          ),

          // Comment content if present
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Get.isDarkMode
                    ? const Color(0xFF0F172A)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Get.isDarkMode ? Colors.white10 : const Color(0xFFE2E8F0),
                ),
              ),
              child: Text(
                comment,
                style: TextStyle(
                  fontSize: 13,
                  color: textColor,
                  height: 1.4,
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              "rating_without_comment".tr,
              style: TextStyle(
                fontSize: 12,
                color: subtitleColor,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(ReviewsController controller) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.rate_review_outlined,
              size: 56,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "no_reviews_matching".tr,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            "reviews_will_appear_after_delivery".tr,
            style: TextStyle(
              fontSize: 13,
              color: subtitleColor,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
