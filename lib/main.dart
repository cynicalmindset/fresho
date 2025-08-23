import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

void main() {
  runApp(FreshoApp());
}

class FreshoApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fresho',
      debugShowCheckedModeBanner: false,
      home: MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  File? _image1;
  File? _image2;
  String _result = "";
  bool _analyzing = false;

  final MLFreshnessAnalyzer _analyzer = MLFreshnessAnalyzer();

  @override
  void initState() {
    super.initState();
    _analyzer.loadModel();
  }

  @override
  void dispose() {
    _analyzer.dispose();
    super.dispose();
  }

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
          _image1 = File(pickedFile.path);
          _image2 = null;
        }
        _result = "";
      });
    }
  }

  Future<void> _analyze() async {
    if (_image1 == null) return;

    setState(() {
      _analyzing = true;
      _result = "Analyzing...";
    });

    try {
      Map<String, dynamic> result;
      
      if (_image2 != null) {
        result = await _analyzer.compareImages(_image1!, _image2!);
        if (!result.containsKey('error')) {
          setState(() {
            _result = "${result['verdict']}\nScore 1: ${result['score1'].toStringAsFixed(1)}\nScore 2: ${result['score2'].toStringAsFixed(1)}";
          });
        } else {
          setState(() {
            _result = "Error: ${result['error']}";
          });
        }
      } else {
        result = await _analyzer.analyzeFreshness(_image1!);
        if (!result.containsKey('error')) {
          setState(() {
            _result = "Score: ${result['freshnessScore'].toStringAsFixed(1)}/100\n${result['recommendation']}\nConfidence: ${result['confidence'].toStringAsFixed(1)}%";
          });
        } else {
          setState(() {
            _result = "Error: ${result['error']}";
          });
        }
      }
    } catch (e) {
      setState(() {
        _result = "Error: $e";
      });
    }

    setState(() {
      _analyzing = false;
    });
  }

  void _clear() {
    setState(() {
      _image1 = null;
      _image2 = null;
      _result = "";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Fresho - AI Freshness Detector"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          if (_image1 != null || _image2 != null) 
            IconButton(onPressed: _clear, icon: Icon(Icons.clear))
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            // Images Display
            if (_image1 != null || _image2 != null)
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    if (_image1 != null) 
                      Expanded(
                        child: Column(
                          children: [
                            Text("Image 1", style: TextStyle(fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(_image1!, height: 150, width: double.infinity, fit: BoxFit.cover),
                            ),
                          ],
                        ),
                      ),
                    if (_image1 != null && _image2 != null) SizedBox(width: 16),
                    if (_image2 != null)
                      Expanded(
                        child: Column(
                          children: [
                            Text("Image 2", style: TextStyle(fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(_image2!, height: 150, width: double.infinity, fit: BoxFit.cover),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            
            SizedBox(height: 20),
            
            // Action Buttons
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: Icon(Icons.camera_alt),
                  label: Text("Take Photo"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
                
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: Icon(Icons.photo_library),
                  label: Text("Gallery"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                  ),
                ),
                
                ElevatedButton.icon(
                  onPressed: _image1 != null && !_analyzing ? _analyze : null,
                  icon: _analyzing ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  ) : Icon(Icons.analytics),
                  label: Text(_analyzing ? "Analyzing..." : "Analyze"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 20),
            
            // Result Display
            if (_result.isNotEmpty)
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey.shade50,
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      _result, 
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, height: 1.5),
                    ),
                  ),
                ),
              ),
              
            // Instructions
            if (_result.isEmpty && _image1 == null)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_camera, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        "Welcome to Fresho!",
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Take or upload photos of fruits/vegetables to analyze their freshness.",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                      ),
                      SizedBox(height: 16),
                      Text(
                        "• Upload 1 image for freshness analysis\n• Upload 2 images to compare freshness",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ML-powered Freshness Analyzer
class MLFreshnessAnalyzer {
  Interpreter? _interpreter;
  bool _modelLoaded = false;
  String _modelError = "";
  bool _useDemoMode = false;

  // Load the TensorFlow Lite model
  Future<void> loadModel() async {
    try {
      print("Loading TensorFlow Lite model...");
      
      // Check if asset exists first
      try {
        ByteData modelData = await rootBundle.load('assets/fruit_classifier.tflite');
        print("Model file found, size: ${modelData.lengthInBytes} bytes");
        
        if (modelData.lengthInBytes < 1000) {
          throw Exception("Model file too small");
        }
      } catch (e) {
        print("Model file issue: $e");
        _useDemoMode = true;
        _modelLoaded = true;
        _modelError = "Using demo mode";
        return;
      }
      
      // Load the actual model
      _interpreter = await Interpreter.fromAsset('assets/fruit_classifier.tflite');
      _modelLoaded = true;
      _modelError = "";
      _useDemoMode = false;
      
      // Debug model information
      var inputDetails = _interpreter!.getInputTensors();
      var outputDetails = _interpreter!.getOutputTensors();
      
      print("Model loaded successfully!");
      print("Input tensors: ${inputDetails.length}");
      print("Output tensors: ${outputDetails.length}");
      
      if (inputDetails.isNotEmpty) {
        print("Input shape: ${inputDetails[0].shape}");
        print("Input type: ${inputDetails[0].type}");
      }
      
      if (outputDetails.isNotEmpty) {
        print("Output shape: ${outputDetails[0].shape}");
        print("Output type: ${outputDetails[0].type}");
      }
      
    } catch (e) {
      print("Failed to load model: $e");
      _modelLoaded = true; // Set to true for demo mode
      _useDemoMode = true;
      _modelError = "Demo mode - model loading failed: $e";
    }
  }

  Future<Map<String, dynamic>> analyzeFreshness(File imageFile) async {
    if (!_modelLoaded) {
      return {'error': 'Model not loaded'};
    }

    try {
      print("Starting analysis...");
      
      if (!await imageFile.exists()) {
        return {'error': 'Image file does not exist'};
      }

      // Use demo mode if model failed to load
      if (_useDemoMode) {
        return _simulateAnalysis(imageFile);
      }

      // Real model processing
      print("Preprocessing image...");
      var input = await _preprocessImage(imageFile);
      
      // Prepare output
      var outputShape = _interpreter!.getOutputTensor(0).shape;
      print("Output shape: $outputShape");
      
      var output = _createOutputBuffer(outputShape);
      
      print("Running inference...");
      _interpreter!.run([input], [output]);
      
      print("Processing results...");
      return _processResults(output);
      
    } catch (e) {
      print("Analysis error: $e");
      return {'error': 'Analysis failed: $e'};
    }
  }

  Future<Map<String, dynamic>> compareImages(File image1, File image2) async {
    try {
      var result1 = await analyzeFreshness(image1);
      var result2 = await analyzeFreshness(image2);

      if (result1.containsKey('error')) {
        return {'error': 'Could not analyze first image'};
      }
      
      if (result2.containsKey('error')) {
        return {'error': 'Could not analyze second image'};
      }

      double score1 = result1['freshnessScore'];
      double score2 = result2['freshnessScore'];
      double confidence1 = result1['confidence'];
      double confidence2 = result2['confidence'];
      
      bool image1Fresher = score1 > score2;
      double difference = (score1 - score2).abs();
      double avgConfidence = (confidence1 + confidence2) / 2;

      return {
        'score1': score1,
        'score2': score2,
        'verdict': _getComparisonVerdict(image1Fresher, difference, avgConfidence),
        'confidence': avgConfidence,
        'result1': result1,
        'result2': result2
      };

    } catch (e) {
      return {'error': 'Comparison failed: $e'};
    }
  }

  Future<List<List<List<List<double>>>>> _preprocessImage(File imageFile) async {
    // Load and decode image
    Uint8List imageBytes = await imageFile.readAsBytes();
    img.Image? image = img.decodeImage(imageBytes);
    
    if (image == null) {
      throw Exception('Could not decode image');
    }

    // Get input shape from model
    var inputShape = _interpreter!.getInputTensor(0).shape;
    print("Input shape: $inputShape");
    
    // Determine dimensions
    int height = 224, width = 224;
    if (inputShape.length >= 4) {
      if (inputShape[1] == 3) {
        // NCHW format
        height = inputShape[2];
        width = inputShape[3];
      } else {
        // NHWC format
        height = inputShape[1];
        width = inputShape[2];
      }
    }

    print("Resizing to: ${width}x$height");
    img.Image resized = img.copyResize(image, width: width, height: height);

    // Convert to format expected by model [1, height, width, 3]
    return [
      List.generate(height, (y) =>
        List.generate(width, (x) {
          final pixel = resized.getPixelSafe(x, y);
          return [
            pixel.r / 255.0,
            pixel.g / 255.0,
            pixel.b / 255.0,
          ];
        })
      )
    ];
  }

  List<List<double>> _createOutputBuffer(List<int> shape) {
    if (shape.length == 2) {
      return List.generate(shape[0], (i) => List.filled(shape[1], 0.0));
    } else {
      // Default to binary classification
      return [[0.0, 0.0]];
    }
  }

  Map<String, dynamic> _processResults(List<List<double>> output) {
    var probabilities = output[0];
    print("Raw output: $probabilities");
    
    double freshProb, notFreshProb;
    
    if (probabilities.length >= 2) {
      freshProb = probabilities[0];
      notFreshProb = probabilities[1];
    } else {
      freshProb = probabilities[0];
      notFreshProb = 1.0 - freshProb;
    }
    
    // Normalize if needed
    double sum = freshProb + notFreshProb;
    if (sum > 0) {
      freshProb /= sum;
      notFreshProb /= sum;
    }
    
    double freshnessScore = freshProb * 100;
    double confidence = (freshProb - notFreshProb).abs() * 100;
    
    return {
      'freshnessScore': freshnessScore,
      'confidence': confidence,
      'isFresh': freshProb > notFreshProb,
      'recommendation': _getRecommendation(freshnessScore, confidence),
      'freshProbability': freshProb,
      'notFreshProbability': notFreshProb,
    };
  }

  // Demo mode - simulate analysis
  Future<Map<String, dynamic>> _simulateAnalysis(File imageFile) async {
    print("Running demo analysis...");
    await Future.delayed(Duration(milliseconds: 1500));
    
    var random = DateTime.now().millisecondsSinceEpoch % 100;
    double freshnessScore = 30.0 + (random % 60).toDouble();
    double confidence = 65.0 + (random % 25).toDouble();
    
    var fileSize = await imageFile.length();
    if (fileSize > 500000) freshnessScore += 10;
    if (fileSize < 100000) freshnessScore -= 10;
    
    freshnessScore = freshnessScore.clamp(0, 100);
    confidence = confidence.clamp(0, 100);
    
    return {
      'freshnessScore': freshnessScore,
      'confidence': confidence,
      'isFresh': freshnessScore > 50,
      'recommendation': _getRecommendation(freshnessScore, confidence) + " (DEMO MODE)",
      'freshProbability': freshnessScore / 100,
      'notFreshProbability': (100 - freshnessScore) / 100,
    };
  }

  String _getRecommendation(double score, double confidence) {
    String level = confidence > 80 ? "High confidence" : 
                   confidence > 60 ? "Medium confidence" : "Low confidence";
    
    if (score >= 80) return "Very fresh - consume soon! ($level)";
    if (score >= 65) return "Fresh - good to eat ($level)";
    if (score >= 50) return "Moderately fresh - eat today ($level)";
    if (score >= 30) return "Quality declining - use quickly ($level)";
    return "demo Poor quality - consider discarding ($level)";
  }

  String _getComparisonVerdict(bool image1Fresher, double difference, double confidence) {
    String winner = image1Fresher ? "First" : "Second";
    String level = confidence > 70 ? "(High confidence)" : 
                   confidence > 50 ? "(Medium confidence)" : "(Low confidence)";
    
    if (difference > 25) return "$winner image is much fresher $level";
    if (difference > 15) return "$winner image is noticeably fresher $level";
    if (difference > 8) return "$winner image appears fresher $level";
    if (difference > 3) return "$winner image seems slightly fresher $level";
    return "Both images appear very similar in freshness $level";
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _modelLoaded = false;
  }
}