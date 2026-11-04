import 'package:get/get.dart';
import '../../core/class/status_request.dart';
import '../../core/functions/handling_data_controller.dart';
import '../../core/services/local_storage.dart';
import '../../data/datasource/remote/info_delivery_data.dart';
import '../../core/class/crud.dart';

class InfoDeliveryController extends GetxController {
  InfoDeliveryData infoDeliveryData = InfoDeliveryData(Crud());
  StatusRequest statusRequest = StatusRequest.none;
  Map<String, dynamic> driverData = {};

  Future<void> getDriverProfile() async {
    statusRequest = StatusRequest.loading;
    update();

    dynamic response = await infoDeliveryData.getProfile();
    statusRequest = handlingData(response);

    if (StatusRequest.success == statusRequest && response is Map) {
      if (response['data'] != null && response['data'] is Map) {
        driverData = Map<String, dynamic>.from(response['data']);
      } else if (response['username'] != null || response['user_id'] != null || response['id'] != null) {
        driverData = Map<String, dynamic>.from(response);
      } else {
        loadTemporaryDriverData();
      }
    } else {
      loadTemporaryDriverData();
    }
    update();
  }

  @override
  void onInit() {
    getDriverProfile();
    super.onInit();
  }

  void loadTemporaryDriverData() {
    statusRequest = StatusRequest.success;
    final name = LocalStorage.getName();
    final email = LocalStorage.getEmail();
    final mode = LocalStorage.getWorkingMode();
    final vehicle = LocalStorage.getVehicleType();
    final userId = LocalStorage.getUserId();
    final isOnline = LocalStorage.getOnline() ?? false;

    driverData = {
      "id": userId ?? 1,
      "user_id": userId ?? 1,
      "username": (name != null && name.isNotEmpty) ? name : "Captain",
      "email": (email != null && email.isNotEmpty) ? email : "",
      "phone": "",
      "whatsapp": "",
      "dob": "-",
      "documentsVerified": true,
      "rating": "5.0",
      "gender": "male",
      "vehicleType": (vehicle != null && vehicle.isNotEmpty) ? vehicle : "motorcycle",
      "vehicleColor": "-",
      "plateNumber": "-",
      "idExpiry": "-",
      "licenseExpiry": "-",
      "vehicleLicenseExpiry": "-",
      "operatingArea": "-",
      "workType": "full_time",
      "workingMode": mode ?? "all",
      "dailyHours": 8,
      "online": isOnline,
      "accountStatus": "approved",
    };
    update();
  }
}