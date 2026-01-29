import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:email_validator/email_validator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ForgotPassword extends StatefulWidget {
  // ignore: use_super_parameters
  const ForgotPassword({Key? key}) : super(key: key);

  @override
  State<ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPassword> {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final Color darkGreen = const Color(0xFFCC5500);


  Future reset() async {
    try{
      if(_formKey.currentState!.validate()){
        await FirebaseAuth.instance.sendPasswordResetEmail(email: _emailController.text.trim());

        final snackBar = SnackBar(
          /// need to set following properties for best effect of awesome_snackbar_content
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          content: AwesomeSnackbarContent(
            title: 'On Nice!',
            message:
            "Password Reset link has been sent successfully!",

            /// change contentType to ContentType.success, ContentType.warning or ContentType.help for variants
            contentType: ContentType.success,
          ),
        );

        // ignore: use_build_context_synchronously
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(snackBar);
      }
    }on FirebaseAuthException catch (e){
      showDialog(
          // ignore: use_build_context_synchronously
          context: context,
          builder: (context){
            return AlertDialog(
              backgroundColor: Colors.red.shade700,
              title: Text("Error Occured:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),),
              content: Text(e.message.toString(), style: TextStyle(color: Color(0xFF003D69)),),
            );
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
    return Scaffold(
      key: scaffoldKey,
      appBar: AppBar(
        backgroundColor: darkGreen,
        title: Text(
          "Reset Password",
          style: GoogleFonts.poppins(
              fontWeight: FontWeight.w300, color: Colors.white),
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Image.asset("images/logo4.png", width: 200,),
                const Text(
                  "Enter your email and we will send you a password reset link in your email.",
                  style: TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 20,),
                TextFormField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: darkGreen),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: darkGreen)
                    ),
                    hintText: "Enter your email",
                    prefixIcon: Icon(Icons.email),
                    fillColor: Colors.white,
                    filled: true
                  ),
                  validator: (value) {
                    bool emailValid = EmailValidator.validate(value!);
                    if(value.isEmpty ){
                      return "Enter your email";
                    }else if(!emailValid){
                      return "Enter a valid email.";
                    }else{
                      return null;
                    }
                  },
                ),
                SizedBox(height: 20,),
                GestureDetector(
                  onTap: reset,
                  child: Container(
                    height: 60,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: darkGreen,
                    ),
                    child: Center(child: Text("Reset Password".toUpperCase(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),)),
                  ),
                ),
                SizedBox(height: 150,)
              ],
            ),
          ),
        ),
      ),
    );
  }
}
