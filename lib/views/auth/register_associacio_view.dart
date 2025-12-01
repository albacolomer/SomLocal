import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterAssociacioView extends StatefulWidget {
  const RegisterAssociacioView({super.key});

  @override
  State<RegisterAssociacioView> createState() => _RegisterAssociacioViewState();
}

class _RegisterAssociacioViewState extends State<RegisterAssociacioView> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nomCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  final TextEditingController _municipiCtrl = TextEditingController();
  final TextEditingController _descripcioCtrl = TextEditingController();

  bool _loading = false;

  Future<void> registerAssociacio() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      /// 🔐 1. Creació Firebase Auth
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text.trim(),
      );

      /// 💾 2. Guardar dades a Firestore
      await FirebaseFirestore.instance.collection("associacions").doc(cred.user!.uid).set({
        "nom": _nomCtrl.text.trim(),
        "email": _emailCtrl.text.trim(),
        "municipi": _municipiCtrl.text.trim(),
        "descripcio": _descripcioCtrl.text.trim(),
        "rol": "associacio",
        "data_registre": DateTime.now(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Associació registrada correctament 🎉")),
      );

      Navigator.pop(context);

    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? "Error inesperat")),
      );
    }

    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        title: const Text("Registrar associació"),
        backgroundColor: const Color(0xFF4C6B30),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: _formKey,
          child: Column(
            children: [

              _input("Nom de l'associació", _nomCtrl),
              const SizedBox(height: 12),

              _input("Correu electrònic", _emailCtrl, type: TextInputType.emailAddress),
              const SizedBox(height: 12),

              _passwordSection(),
              const SizedBox(height: 12),

              _input("Municipi o zona d'actuació", _municipiCtrl),
              const SizedBox(height: 12),

              _input("Descripció (opcional)", _descripcioCtrl, required:false, maxLines:3),
              const SizedBox(height: 25),

              _loading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4C6B30),
                      minimumSize: const Size(double.infinity,50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: registerAssociacio,
                    child: const Text("Crear associació",style:TextStyle(fontSize:18,color:Colors.white)),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  /// Inputs generalitzats
  Widget _input(String label, TextEditingController ctrl,
      {bool required=true,int maxLines=1,TextInputType type=TextInputType.text}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      maxLines: maxLines,
      validator: (v){
        if(required && (v==null || v.isEmpty)) return "Camp obligatori";
        return null;
      },
      decoration: InputDecoration(
        filled:true,
        fillColor:const Color(0xFFEDEDED),
        labelText:label,
        border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide.none),
      ),
    );
  }

  Widget _passwordSection(){
    return Column(
      children: [
        _input("Contrasenya", _passwordCtrl),
        const SizedBox(height:12),
        TextFormField(
          controller:_confirmCtrl,
          obscureText:true,
          validator:(v)=>v!=_passwordCtrl.text ?"Les contrasenyes no coincideixen" : null,
          decoration:InputDecoration(
            filled:true,
            fillColor:const Color(0xFFEDEDED),
            labelText:"Confirmar contrasenya",
            border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide.none),
          ),
        )
      ],
    );
  }
}
