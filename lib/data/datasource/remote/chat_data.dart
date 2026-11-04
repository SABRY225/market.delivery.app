import '../../../core/class/crud.dart';
import 'linkapi.dart';

class ChatData {
  final Crud crud;

  ChatData(this.crud);

  Future<Object> getMessages(String type, String id) async {
    final response = await crud.getData('${AppLink.chats}/$type/$id');
    return response.fold((failure) => failure, (data) => data);
  }

  Future<Object> sendMessage(String type, String id, String messageText) async {
    final response = await crud.postData(
      '${AppLink.chats}/$type/$id/messages',
      {'messageText': messageText},
    );
    return response.fold((failure) => failure, (data) => data);
  }
}
