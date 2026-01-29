import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:updated_ovosmart/authentications/authgate.dart';
import 'package:updated_ovosmart/screens/dashboard.dart';
import 'package:updated_ovosmart/screens/smart-tray.dart';

import '../screens/egg_sorting.dart';
import '../screens/notification_screen.dart';
import '../screens/profile_setting_screen.dart';

class DrawerService extends StatefulWidget {
  const DrawerService({super.key});

  @override
  State<DrawerService> createState() => _DrawerServiceState();
}

class _DrawerServiceState extends State<DrawerService> {
  final Color darkGreen = const Color(0xFFCC5500);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(width: 250, child: Drawer(
        backgroundColor: darkGreen,
        child: Column(
          children: [
            DrawerHeader(child: Image.asset("images/logo2.png", width: 200,)),
            ListTile(
              leading: Icon(Icons.data_thresholding_sharp, color: Colors.white,),
              onTap: (){
                Navigator.push(context, MaterialPageRoute(builder: (context)=>OvoSmartDashboard()));
              },
              title: Text("Dashboard".toUpperCase(), style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),),
            ),
            ListTile(
              leading: Icon(Icons.egg, color: Colors.white,),
              onTap: (){
                Navigator.push(context, MaterialPageRoute(builder: (context)=>Dashboard()));
              },
              title: Text("Smart Tray".toUpperCase(), style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),),
            ),
            ListTile(
              leading: Icon(Icons.egg_outlined, color: Colors.white,),
              onTap: (){
                Navigator.push(context, MaterialPageRoute(builder: (context)=>EggDashboard()));
              },
              title: Text("Egg Sorting".toUpperCase(), style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),),
            ),
            // ListTile(
            //   leading: Icon(Icons.control_camera, color: Colors.white,),
            //   onTap: (){
            //     // Navigator.push(context, MaterialPageRoute(builder: (context)=>OvoSmartControlPage()));
            //   },
            //   title: Text("Control Panel".toUpperCase(), style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),),
            // ),
            ListTile(
              leading: Icon(Icons.notifications_sharp, color: Colors.white,),
              onTap: (){
                Navigator.push(context, MaterialPageRoute(builder: (context)=>NotificationScreen()));
              },
              title: Text("Notification".toUpperCase(), style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),),
            ),
            ListTile(
              leading: Icon(Icons.settings, color: Colors.white,),
              onTap: (){
                Navigator.push(context, MaterialPageRoute(builder: (context)=>ProfileSettings()));
              },
              title: Text("Settings".toUpperCase(), style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),),
            ),
            Spacer(),
            GestureDetector(
              onTap: () async {
                final shouldLogout = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text("Confirm Logout"),
                    content: Text("Are you sure you want to logout?"),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text("Cancel"),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text("Logout", style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
      
                if (shouldLogout == true) {
                  await FirebaseAuth.instance.signOut();
      
                  // Show snackbar alert
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Logout successful.',
                        style: TextStyle(color: Colors.white),
                      ),
                      backgroundColor: Colors.green.shade700,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
      
                  // Navigate to login/auth checker after short delay
                  Future.delayed(Duration(milliseconds: 800), () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => AuthGate()),
                    );
                  });
                }
              },
              child: Container(
                margin: EdgeInsets.symmetric(vertical: 20),
                padding: EdgeInsets.symmetric(horizontal: 10),
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white
                ),child: Row(
                children: [
                  Icon(Icons.logout, color: darkGreen,),
                  SizedBox(width: 20,),
                  Text("Logout".toUpperCase(), style: TextStyle(fontSize: 14, color: darkGreen, fontWeight: FontWeight.bold),)
                ],
              ),
              ),
            )
          ],
        ),
      ),),
    );
  }
}
