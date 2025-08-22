import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
void main(){
  runApp(FreshoApp());
}


class FreshoApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fresho',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.green,
      ),
      home: Homescreen(),
    );
  }
}

class Homescreen extends StatelessWidget{
  const Homescreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Fresho"),),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(child: Text("Menu"),),
            ListTile(
              title: const Text("Home"),
              onTap: (){
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (context)=>const Homescreen()),);
              },
            ),
            ListTile(
              title: const Text("stats"),
              onTap: (){
                Navigator.push(context, MaterialPageRoute(builder: (context) => StatsScreen()),
                );
              },
            ),
            ListTile(
              title: const Text("settings"),
              onTap: (){},
            )
          ],
        ),
      ),
       body: Center(
        child: ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const CheckFreshnessScreen()),
            );
          },
          child: const Text("Check Freshness"),
      ),
       ),
    );
  }
}

class AppDrawer extends StatelessWidget{
  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: Colors.green),
            child: Text("Fresho Menu", style: TextStyle(color: Colors.white , fontSize: 20),),
          ),
          ListTile(
            leading: Icon(Icons.home),
            title: Text("Home"),
            onTap: ()=>Navigator.pop(context),
          ),
          ListTile(
            leading: Icon(Icons.bar_chart),
            title: Text("Stats"),
            onTap: (){
              Navigator.push(context, MaterialPageRoute(builder: (context)=>StatsScreen()));
            },
          ),
          ListTile(
            leading: Icon(Icons.settings),
            title: Text("settings"),
            onTap: (){},
          )
        ],
      ),
    );
  }
}

class StatsScreen extends StatelessWidget{
  @override
  Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(title: Text("stats"),),
    body: Center(
      child: Text("Freshness will appear here."),
    ),
  );
  }
}


class CheckFreshnessScreen extends StatefulWidget {
  const CheckFreshnessScreen({super.key});

  @override
  State<CheckFreshnessScreen> createState() => _CheckFreshnessScreenState();
}

class _CheckFreshnessScreenState extends State<CheckFreshnessScreen> {
  File? _image1;
  File? _image2;

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);

    if (pickedFile != null) {
      setState(() {
        if (_image1 == null) {
          _image1 = File(pickedFile.path);
        } else if (_image2 == null) {
          _image2 = File(pickedFile.path);
        } else {
          // If both already filled, replace the first one (or show a dialog)
          _image1 = File(pickedFile.path);
          _image2 = null; // reset second so user can re-add
        }
      });
    }
  }
  void _comapreimage(){
    showDialog(context: 
    context,
     builder:(context)=>AlertDialog(
      title: const Text("comparingggg"),
      content: const Text("image comparision in progress..."),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("ok"))
      ],
     ),);
  }

  @override
  Widget build(BuildContext context) {
    bool bothSelected = _image1 != null && _image2 != null;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Check Freshness"),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_image1 != null || _image2 != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_image1 != null) Image.file(_image1!, height: 150),
                  const SizedBox(width: 10),
                  if (_image2 != null) Image.file(_image2!, height: 150),
                ],
              ),
              const SizedBox(height: 20),
            ],

            // One button for camera
            SizedBox(
              width: 220,
              child: ElevatedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt),
                label: const Text("Take Photo"),
              ),
            ),
            const SizedBox(height: 10),

            // One button for gallery
            SizedBox(
              width: 220,
              child: ElevatedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo),
                label: const Text("Upload from Gallery"),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 220,
              child: ElevatedButton.icon(onPressed: bothSelected? _comapreimage: null,
               label: const Text("compare"),
               icon: const Icon(Icons.compare),),
            )
          ],
        ),
      ),
    );
  }
}
