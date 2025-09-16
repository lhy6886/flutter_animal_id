import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'classifier.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Animal ID',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final Classifier _classifier = Classifier();
  final ImagePicker _picker = ImagePicker();

  File? _selectedImage;
  String _result = '正在加载模型...';
  bool _modelReady = false;

  @override
  void initState() {
    super.initState();
    _initModel();
  }

  Future<void> _initModel() async {
    await _classifier.load();
    setState(() {
      _modelReady = true;
      _result = '请选择一张图片进行识别';
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    if (!_modelReady) return; // 避免模型没加载好就推理
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
        _result = "识别中...";
      });

      final prediction = await _classifier.predict(_selectedImage!);
      setState(() {
        _result = prediction;
      });
    }
  }

  @override
  void dispose() {
    _classifier.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Animal ID')),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_selectedImage != null)
                Image.file(_selectedImage!, height: 250)
              else
                const Icon(Icons.pets, size: 120, color: Colors.grey),

              const SizedBox(height: 20),
              Text(
                _result,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18),
              ),

              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: _modelReady
                        ? () => _pickImage(ImageSource.gallery)
                        : null, // 模型没加载完按钮不可点
                    icon: const Icon(Icons.photo),
                    label: const Text('从相册选择'),
                  ),
                  const SizedBox(width: 20),
                  ElevatedButton.icon(
                    onPressed: _modelReady
                        ? () => _pickImage(ImageSource.camera)
                        : null,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('拍照识别'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
