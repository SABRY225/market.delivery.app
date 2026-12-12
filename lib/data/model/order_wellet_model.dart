class OrderWeeletModel {
  final String orderId;
  final String time;
  final bool isToday;
  final String restaurantName;
  final String itemType; // 'order' or 'trip'
  final String contractType; // 'deferred', 'non_deferred', 'trip'
  final bool isDeferred;
  final double orderValue;
  final double companyCommission;
  final double amountOwed;
  final double totalPaidToRestaurant;

  bool get isTrip => itemType == 'trip';

  OrderWeeletModel({
    required this.orderId,
    required this.time,
    required this.isToday,
    required this.restaurantName,
    this.itemType = 'order',
    this.contractType = 'non_deferred',
    this.isDeferred = false,
    this.orderValue = 0.0,
    this.companyCommission = 0.0,
    this.amountOwed = 0.0,
    required this.totalPaidToRestaurant,
  });

  factory OrderWeeletModel.fromJson(Map<String, dynamic> json) {
    final owed =
        (json['amountOwed'] as num?)?.toDouble() ??
        (json['totalPaidToRestaurant'] as num?)?.toDouble() ??
        (json['total'] as num?)?.toDouble() ??
        0.0;

    return OrderWeeletModel(
      orderId:
          (json['orderId'] ?? json['orders_id'] ?? json['id'] ?? 'N/A')
              .toString(),
      time: (json['time'] ?? json['delivered_at'] ?? '').toString(),
      isToday: json['isToday'] == true,
      restaurantName:
          (json['restaurantName'] ??
                  json['vendorName'] ??
                  json['vendor'] ??
                  'مطعم')
              .toString(),
      itemType: (json['itemType'] ?? 'order').toString(),
      contractType: (json['contractType'] ?? 'non_deferred').toString(),
      isDeferred: json['isDeferred'] == true || json['contractType'] == 'deferred',
      orderValue:
          (json['orderValue'] as num?)?.toDouble() ??
          (json['total'] as num?)?.toDouble() ??
          0.0,
      companyCommission:
          (json['companyCommission'] as num?)?.toDouble() ?? 0.0,
      amountOwed: owed,
      totalPaidToRestaurant: owed,
    );
  }
}