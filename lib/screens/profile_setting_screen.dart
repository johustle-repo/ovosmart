import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_profile_picture/flutter_profile_picture.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:top_snackbar_flutter/custom_snack_bar.dart';
import 'package:top_snackbar_flutter/top_snack_bar.dart';

import '../services/drawer_service.dart';

class ProfileSettings extends StatefulWidget {
  const ProfileSettings({Key? key}) : super(key: key);

  @override
  State<ProfileSettings> createState() => _ProfileSettingsState();
}

class _ProfileSettingsState extends State<ProfileSettings> {
  final Color darkGreen = const Color(0xFFCC5500);
  final User? user = FirebaseAuth.instance.currentUser;

  // Firestore
  final CollectionReference usersCol =
  FirebaseFirestore.instance.collection('users');

  // View state
  String? fullname;
  String? userName;
  String? email;
  String? profilePicUrl;
  String? address;
  String? birthday;
  String? usertimestamp; // formatted createdAt

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  Future<void> fetchUserData() async {
    if (user == null) {
      _toastError('No User Authenticated!');
      return;
    }

    try {
      // ✅ Read by UID (faster, canonical)
      final doc = await usersCol.doc(user!.uid).get();
      if (!doc.exists) {
        // create a minimal doc so next writes succeed
        await usersCol.doc(user!.uid).set({
          'displayName': user!.displayName ?? '',
          'email': user!.email ?? '',
          'role': 'user',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'provider': user!.providerData.isNotEmpty
              ? user!.providerData.first.providerId
              : 'unknown',
        }, SetOptions(merge: true));
        // continue with UI defaults
      }

      final data = (await usersCol.doc(user!.uid).get()).data() as Map<String, dynamic>? ?? {};

      final Timestamp? createdTs = data['createdAt'] as Timestamp?;
      final created = createdTs?.toDate();
      final formatted = created != null
          ? DateFormat('MMM dd, yyyy hh:mm:ss a').format(created)
          : '—';

      setState(() {
        fullname = (data['displayName'] ?? user!.displayName ?? '').toString();
        userName = (data['username'] ?? '').toString();
        email    = (data['email'] ?? user!.email ?? '').toString();
        profilePicUrl = (data['profile_pic'] ?? '').toString();
        address  = (data['address'] ?? '').toString();
        birthday = (data['birthday'] ?? '').toString();
        usertimestamp = formatted;
      });
    } catch (e) {
      _toastError('Failed to fetch user data!');
    }
  }

  Future<void> updateProfile() async {
    String newFullName = fullname ?? '';
    String newUsername = userName ?? '';
    String newBirthday = birthday ?? '';
    String newAddress  = address ?? '';

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Update Profile", style: GoogleFonts.poppins(color: darkGreen)),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: TextEditingController(text: newFullName),
                  onChanged: (v) => newFullName = v,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                TextField(
                  controller: TextEditingController(text: newUsername),
                  onChanged: (v) => newUsername = v,
                  decoration: const InputDecoration(labelText: 'Username'),
                ),
                TextField(
                  controller: TextEditingController(text: newBirthday),
                  onChanged: (v) => newBirthday = v,
                  decoration: const InputDecoration(labelText: 'Birthday'),
                ),
                TextField(
                  controller: TextEditingController(text: newAddress),
                  onChanged: (v) => newAddress = v,
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await updateUserProfile(newFullName, newUsername, newBirthday, newAddress);
                if (context.mounted) Navigator.pop(context);
              },
              style: ButtonStyle(backgroundColor: WidgetStateProperty.all<Color>(darkGreen)),
              child: const Text('Save Changes', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> updateUserProfile(
      String newFullName, String newUsername, String newBirthday, String newAddress) async {
    if (user == null) return;
    try {
      // ✅ Write back using the same field names your app already uses
      await usersCol.doc(user!.uid).set({
        'displayName': newFullName,
        'username': newUsername,
        'birthday': newBirthday,
        'address': newAddress,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      setState(() {
        fullname = newFullName;
        userName = newUsername;
        address  = newAddress;
        birthday = newBirthday;
      });

      _toastOk('User profile updated successfully!');
    } catch (e) {
      _toastError('Failed to update user data!');
    }
  }

  void _toastOk(String msg) {
    final overlay = Overlay.of(context);
    if (overlay != null) {
      showTopSnackBar(overlay, CustomSnackBar.success(message: msg));
    }
  }

  void _toastError(String msg) {
    final overlay = Overlay.of(context);
    if (overlay != null) {
      showTopSnackBar(overlay, CustomSnackBar.error(message: msg));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "ACCOUNT SETTINGS",
          style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 5, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: darkGreen,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: DrawerService(),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.only(bottom: 20, right: 15, left: 15),
              width: double.infinity,
              color: darkGreen,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),
                    CircleAvatar(
                      radius: 63,
                      backgroundColor: Colors.cyan.shade50,
                      child: ProfilePicture(
                        name: (fullname?.isNotEmpty ?? false) ? fullname! : (email ?? 'N'),
                        radius: 60,
                        fontsize: 40,
                        img: (profilePicUrl != null && profilePicUrl!.isNotEmpty) ? profilePicUrl : null,
                        random: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      (fullname?.isNotEmpty ?? false) ? fullname! : 'Full Name',
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold, fontSize: 20, color: Colors.white),
                    ),
                    Text(
                      email ?? 'Email Address',
                      style: GoogleFonts.raleway(fontSize: 16, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 15),
            Text(
              "P E R S O N A L  I N F O R M A T I O N",
              style: GoogleFonts.poppins(fontSize: 18, color: darkGreen, fontWeight: FontWeight.bold),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Divider(height: 30, thickness: 3, color: darkGreen),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                children: [
                  _infoRow("Fullname:", fullname ?? ''),
                  const SizedBox(height: 20),
                  _infoRow("Username:", userName ?? ''),
                  const SizedBox(height: 20),
                  _infoRow("Email:", email ?? ''),
                  const SizedBox(height: 20),
                  _infoRow("Address:", address ?? ''),
                  const SizedBox(height: 20),
                  _infoRow("Birthdate:", birthday ?? ''),
                  const SizedBox(height: 20),
                  _multiRow("Date of Registration:", usertimestamp ?? '—'),
                  Divider(height: 35, thickness: 3, color: darkGreen),
                  const SizedBox(height: 15),
                  GestureDetector(
                    onTap: updateProfile,
                    child: Container(
                      width: 160,
                      height: 40,
                      decoration: BoxDecoration(
                          color: darkGreen, borderRadius: BorderRadius.circular(10)),
                      child: Center(
                        child: Text(
                          "UPDATE PROFILE",
                          style: GoogleFonts.poppins(
                              fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(6),
      width: double.infinity,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        color: Colors.white,
        border: Border.all(color: darkGreen, width: 1),
      ),
      child: Row(
        children: [
          Text(label, style: GoogleFonts.raleway(fontSize: 18, fontWeight: FontWeight.bold)),
          Flexible(child: Text(value, overflow: TextOverflow.ellipsis, style: GoogleFonts.raleway(fontSize: 18))),
        ],
      ),
    );
  }

  Widget _multiRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(6),
      width: double.infinity,
      height: 70,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        color: Colors.white,
        border: Border.all(color: darkGreen, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.raleway(fontSize: 18, fontWeight: FontWeight.bold)),
          Text(value, style: GoogleFonts.raleway(fontSize: 18)),
        ],
      ),
    );
  }
}
