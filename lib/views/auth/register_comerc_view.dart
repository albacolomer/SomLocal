import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterComercView extends StatefulWidget {
  const RegisterComercView({super.key});

  @override
  State<RegisterComercView> createState() => _RegisterComercViewState();
}

class _RegisterComercViewState extends State<RegisterComercView> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nomCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();
  final TextEditingController _adrecaCtrl = TextEditingController();
  final TextEditingController _descripcioCtrl = TextEditingController();
  final TextEditingController _telefonCtrl = TextEditingController();

  String categoriaSeleccionada = "General";
  final List<String> categories = [
    "General","Moda","Hostaleria","Alimentació","Salut i bellesa",
    "Tecnologia","Serveis","Esport","Altres"
  ];

  bool _loading = false;

  Future<void> registerComerc() async {
    if(!_formKey.currentState!.validate()) return;
    setState(()=>_loading = true);

    try {
      final cred = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: _emailCtrl.text.trim(), password: _passwordCtrl.text.trim());

      await FirebaseFirestore.instance.collection("comercos").doc(cred.user!.uid).set({
        "nom": _nomCtrl.text.trim(),
        "email": _emailCtrl.text.trim(),
        "categoria": categoriaSeleccionada,
        "adreca": _adrecaCtrl.text.trim(),
        "descripcio": _descripcioCtrl.text.trim(),
        "telefon": _telefonCtrl.text.trim(),
        "logo_url": null,
        "rol":"comerc",
        "data_registre": DateTime.now()
      });

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Comerç registrat correctament! 🎉")));
      Navigator.pop(context);

    } on FirebaseAuthException catch(e){
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? "Error inesperat")));
    }

    setState(()=>_loading=false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        title: const Text("Registrar comerç"),
        backgroundColor: const Color(0xFF4C6B30),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [

              _input("Nom del comerç", _nomCtrl),
              const SizedBox(height: 12),

              _input("Correu electrònic", _emailCtrl, type: TextInputType.emailAddress),
              const SizedBox(height: 12),

              _passwordSection(),
              const SizedBox(height: 12),

              // Dropdown categoria
              DropdownButtonFormField(
                value: categoriaSeleccionada,
                items: categories.map((e)=>DropdownMenuItem(value:e, child:Text(e))).toList(),
                onChanged:(v)=>setState(()=>categoriaSeleccionada=v!),
                decoration:_decor("Categoria"),
              ),
              const SizedBox(height: 12),

              _input("Adreça del comerç", _adrecaCtrl),
              const SizedBox(height: 12),

              _input("Telèfon (opcional)", _telefonCtrl, required:false),
              const SizedBox(height: 12),

              _input("Descripció (opcional)", _descripcioCtrl, maxLines:3, required:false),
              const SizedBox(height: 25),

              _loading
                ? const Center(child:CircularProgressIndicator())
                : ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4C6B30),
                      minimumSize: const Size(double.infinity,50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                    ),
                    onPressed: registerComerc,
                    child: const Text("Crear comerç",style:TextStyle(fontSize:18,color:Colors.white)),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  // Widgets auxiliars
  Widget _input(String label, TextEditingController ctrl,{bool required=true,int maxLines=1,TextInputType type=TextInputType.text}){
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      maxLines:maxLines,
      validator:(v){
        if(required && (v==null||v.isEmpty)) return "Camp obligatori";
        return null;
      },
      decoration:_decor(label),
    );
  }

  Widget _passwordSection(){
    return Column(
      children: [
        _input("Contrasenya", _passwordCtrl),
        const SizedBox(height: 12),
        TextFormField(
          controller:_confirmCtrl,
          obscureText:true,
          validator:(v)=>v!=_passwordCtrl.text ? "Les contrasenyes no coincideixen" : null,
          decoration:_decor("Confirmar contrasenya"),
        )
      ],
    );
  }

  InputDecoration _decor(String label){
    return InputDecoration(
      labelText:label,
      filled:true,
      fillColor:const Color(0xFFEDEDED),
      border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide.none),
    );
  }
}
