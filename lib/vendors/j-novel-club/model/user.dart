import 'package:kuebiko_client/kuebiko_client.dart';
import '../../unsupported.dart';
import 'package:kuebiko_web_client/vendors/j-novel-club/http_client.dart';
import 'package:kuebiko_web_client/vendors/j-novel-club/model/book.dart';

class JNovelClubUser with UnsupportedUser implements User {
  final String _id;
  final String _email;
  final String _nickname;
  final JNovelClubHttpClient _httpClient;

  JNovelClubUser(this._id, this._email, this._nickname, this._httpClient);

  @override
  String get email => _email;

  @override
  String get name => _nickname;

  @override
  List<String> roles = ['User'];

  @override
  Future<void> adminUpdate() {
    // no support
    throw UnimplementedError();
  }

  @override
  Future<void> delete(String password) {
    // no support
    throw UnimplementedError();
  }

  @override
  Future<List<Book>> finishedBooks() async {
    return [];
  }

  /// The id of J-Novel Club has letters; as number the same on every start.
  @override
  int get id => JNovelClubBook.stableId(_id);

  @override
  set newPassword(String newPassword) {
    // TODO: implement newPassword
  }

  @override
  Future<List<Book>> readingBooks() async {
    return [];
  }

  @override
  Future<List<Book>> unreadBooks() async {
    return [];
  }

  @override
  Future<void> update(String passwords) {
    // support later
    throw UnimplementedError();
  }

  @override
  set email(String email) {
    // wont be implemented
  }

  @override
  set name(String name) {
    // wont be implemented
  }
}