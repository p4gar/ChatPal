class UserData {
  static final UserData _instance = UserData._internal();
  factory UserData() => _instance;
  UserData._internal();

  String? phoneNumber;
  String? name;
  String? email;
  String? address;
  String? bio;
}
