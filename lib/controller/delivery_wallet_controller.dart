import 'dart:convert';
import 'package:delivery/core/services/local_storage.dart';
import 'package:delivery/data/datasource/remote/linkapi.dart';
import 'package:delivery/data/model/order_wellet_model.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class DeliveryWalletController extends GetxController {
  double _receivedCustody = 0.0;
  List<OrderWeeletModel> _ordersLog = [];

  bool _isLoading = false;
  String? _errorMessage;

  double get receivedCustody => _receivedCustody;
  List<OrderWeeletModel> get ordersLog => _ordersLog;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalOrdersCount => _ordersLog.length;

  double get totalPaidToRestaurants {
    return _ordersLog.fold(
      0.0,
      (sum, order) => sum + order.totalPaidToRestaurant,
    );
  }

  double get amountToHandOver => _receivedCustody - totalPaidToRestaurants;

  @override
  void onInit() {
    super.onInit();
    fetchWalletData();
  }

  Future<void> fetchWalletData() async {
    _isLoading = true;
    _errorMessage = null;
    update();

    try {
      final userId = LocalStorage.getUserId();
      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };
      final token = LocalStorage.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http
          .get(
            Uri.parse('${AppLink.walletInfo}/$userId/wallet-info'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['receivedCustody'] != null) {
          _receivedCustody = (data['receivedCustody'] as num).toDouble();
        } else if (data['data'] != null && data['data']['receivedCustody'] != null) {
          _receivedCustody = (data['data']['receivedCustody'] as num).toDouble();
        } else if (data['total_amount'] != null) {
          _receivedCustody = (data['total_amount'] as num).toDouble();
        } else if (data['data'] != null && data['data']['total_amount'] != null) {
          _receivedCustody = (data['data']['total_amount'] as num).toDouble();
        } else {
          _receivedCustody = 0.0;
        }

        List? rawOrders;
        if (data['ordersLog'] is List) {
          rawOrders = data['ordersLog'];
        } else if (data['data'] != null && data['data']['ordersLog'] is List) {
          rawOrders = data['data']['ordersLog'];
        } else if (data['data'] != null && data['data']['orders'] is List) {
          rawOrders = data['data']['orders'];
        } else if (data['orders'] is List) {
          rawOrders = data['orders'];
        }

        if (rawOrders != null && rawOrders.isNotEmpty) {
          _ordersLog = rawOrders
              .map((item) => OrderWeeletModel.fromJson(Map<String, dynamic>.from(item)))
              .toList();
        } else {
          _ordersLog = [];
        }
      } else {
        _errorMessage = 'Server data fetch failed: ${response.statusCode}';
      }
    } catch (e) {
      _errorMessage = 'Network error: $e';
    } finally {
      _isLoading = false;
      update();
    }
  }

}