import 'package:chatpal/edit_profile_page.dart';
import 'package:chatpal/user_data.dart';
import 'package:flutter/material.dart';

class ProfileIconButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const ProfileIconButton({this.onPressed, super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.account_circle),
      onPressed: onPressed ?? () {
        Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => EditProfilePage(phoneNumber: UserData().phoneNumber,)),
      );
      },
    );
  }
}
