import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class Classifier {
  static const String modelFile = 'assets/model.tflite'; // ✅ 加上 assets/
  static const String labelFile = 'assets/labels.txt';

  List<String> _labels = [];
  Interpreter? _interpreter;
  bool _initialized = false;

  /// 加载模型和标签
  Future<void> load() async {
    try {
      print("🔄 正在加载模型和标签...");
      // 加载标签
      final labelsRaw = await rootBundle.loadString(labelFile);
      _labels = labelsRaw
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      print("✅ 标签加载完成，共 ${_labels.length} 个");

      // 加载 tflite 模型
      _interpreter = await Interpreter.fromAsset(modelFile);
      print("✅ 模型加载完成");

      // 打印输入输出张量信息
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      final outputType = _interpreter!.getOutputTensor(0).type;
      print("📐 输入张量 shape: $inputShape");
      print("📐 输出张量 shape: $outputShape");
      print("📐 输出张量类型: $outputType");

      _initialized = true;
    } catch (e) {
      print("❌ 加载模型失败: $e");
      _initialized = false;
    }
  }

  /// 预测图片类别
  Future<String> predict(File imageFile) async {
    if (!_initialized) {
      return '❌ 模型未加载';
    }

    try {
      final rawBytes = await imageFile.readAsBytes();
      final image = img.decodeImage(rawBytes);
      if (image == null) {
        return '❌ 无法解码图片';
      }

      // 调整图片大小到 224x224
      final resized = img.copyResize(image, width: 224, height: 224);

      // ✅ 生成符合 [1, 3, 224, 224] 的输入
      final inputTensor = List.generate(
        1,
            (_) => List.generate(
          3,
              (_) => List.generate(224, (_) => List.filled(224, 0.0)),
        ),
      );

      for (int y = 0; y < 224; y++) {
        for (int x = 0; x < 224; x++) {
          final pixel = resized.getPixel(x, y);
          inputTensor[0][0][y][x] = pixel.r / 255.0;
          inputTensor[0][1][y][x] = pixel.g / 255.0;
          inputTensor[0][2][y][x] = pixel.b / 255.0;
        }
      }

      // 构建输出 buffer
      final outputTensor = _interpreter!.getOutputTensor(0);
      final outputShape = outputTensor.shape;
      final outputType = outputTensor.type;
      final output = _createOutputBuffer(outputShape, outputType);

      // ✅ 执行推理
      _interpreter!.run(inputTensor, output);

      print("📊 原始输出: $output");

      // 解析结果
      final scores = output[0] as List;
      int maxIndex = 0;
      double maxScore = scores[0].toDouble();

      for (int i = 1; i < scores.length; i++) {
        final score = scores[i].toDouble();
        if (score > maxScore) {
          maxScore = score;
          maxIndex = i;
        }
      }

      return "${_labels[maxIndex]} ${(maxScore * 100).toStringAsFixed(1)}%";
    } catch (e) {
      print("❌ 预测出错: $e");
      return '❌ 预测失败';
    }
  }

  /// 根据模型输出 shape 构造输出 buffer
  List _createOutputBuffer(List<int> shape, TensorType type) {
    dynamic buffer;
    if (type == TensorType.float32) {
      buffer = List<double>.filled(shape.reduce((a, b) => a * b), 0);
    } else if (type == TensorType.uint8) {
      buffer = List<int>.filled(shape.reduce((a, b) => a * b), 0);
    } else {
      throw Exception("❌ 不支持的输出类型: $type");
    }
    return [buffer];
  }

  void close() {
    _interpreter?.close();
  }
}
