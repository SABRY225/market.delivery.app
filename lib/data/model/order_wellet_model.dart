class OrderWeeletModel {
  final String orderId;
  final String time;
  final bool isToday;
  final String restaurantName;
  final double totalPaidToRestaurant;

  OrderWeeletModel({
    required this.orderId,
    required this.time,
    required this.isToday,
    required this.restaurantName,
    required this.totalPaidToRestaurant,
  });

  factory OrderWeeletModel.fromJson(Map<String, dynamic> json) {
    return OrderWeeletModel(
      orderId: (json['orderId'] ?? json['orders_id'] ?? json['id'] ?? 'N/A').toString(),
      time: (json['time'] ?? json['delivered_at'] ?? '').toString(),
      isToday: json['isToday'] == true,
      restaurantName: (json['restaurantName'] ?? json['vendorName'] ?? json['vendor'] ?? 'مطعم').toString(),
      totalPaidToRestaurant:
          (json['totalPaidToRestaurant'] as num?)?.toDouble() ??
          (json['total'] as num?)?.toDouble() ??
          0.0,
    );
  }
}