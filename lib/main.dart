import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;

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

  final SimpleFreshnessAnalyzer _analyzer = SimpleFreshnessAnalyzer();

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

    Map<String, dynamic> result;
    
    if (_image2 != null) {
      result = await _analyzer.compareImages(_image1!, _image2!);
      if (!result.containsKey('error')) {
        _result = "${result['verdict']}\nScore 1: ${result['score1'].toStringAsFixed(1)}\nScore 2: ${result['score2'].toStringAsFixed(1)}";
      } else {
        _result = "Error: ${result['error']}";
      }
    } else {
      result = await _analyzer.analyzeFreshness(_image1!);
      if (!result.containsKey('error')) {
        _result = "Score: ${result['freshnessScore'].toStringAsFixed(1)}/100\n${result['recommendation']}";
      } else {
        _result = "Error: ${result['error']}";
      }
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
        title: Text("Fresho"),
        actions: [
          if (_image1 != null) IconButton(onPressed: _clear, icon: Icon(Icons.clear))
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            // Images
            if (_image1 != null || _image2 != null)
              Row(
                children: [
                  if (_image1 != null) 
                    Expanded(child: Image.file(_image1!, height: 150, fit: BoxFit.cover)),
                  SizedBox(width: 8),
                  if (_image2 != null)
                    Expanded(child: Image.file(_image2!, height: 150, fit: BoxFit.cover)),
                ],
              ),
            
            SizedBox(height: 20),
            
            // Buttons
            Center(
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: () => _pickImage(ImageSource.camera),
                    child: Text("Take Photo"),
                  ),
                  
                  SizedBox(height: 10),
                  
                  ElevatedButton(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    child: Text("Upload from Gallery"),
                  ),
                  
                  SizedBox(height: 10),
                  
                  ElevatedButton(
                    onPressed: _image1 != null && !_analyzing ? _analyze : null,
                    child: _analyzing ? Text("Analyzing...") : Text("Analyze"),
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 20),
            
            // Result
            if (_result.isNotEmpty)
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_result, textAlign: TextAlign.center),
              ),
          ],
        ),
      ),
    );
  }
}

// Simplified Freshness Analyzer
class SimpleFreshnessAnalyzer {
  
  Future<Map<String, dynamic>> analyzeFreshness(File imageFile) async {
    try {
      img.Image? image = img.decodeImage(imageFile.readAsBytesSync());
      if (image == null) return {'error': 'Could not process image'};

      img.Image resized = img.copyResize(image, width: 300, height: 300);

      double brightness = _calculateBrightness(resized);
      double colorfulness = _calculateColorfulness(resized);
      double sharpness = _calculateSharpness(resized);
      double greenness = _calculateGreenness(resized);
      
      double freshnessScore = _calculateFreshnessScore(brightness, colorfulness, sharpness, greenness);

      return {
        'freshnessScore': freshnessScore,
        'isFresh': freshnessScore > 60,
        'recommendation': _getRecommendation(freshnessScore),
      };

    } catch (e) {
      return {'error': 'Analysis failed: $e'};
    }
  }

  Future<Map<String, dynamic>> compareImages(File image1, File image2) async {
    try {
      var result1 = await analyzeFreshness(image1);
      var result2 = await analyzeFreshness(image2);

      if (result1.containsKey('error') || result2.containsKey('error')) {
        return {'error': 'Could not analyze images'};
      }

      double score1 = result1['freshnessScore'];
      double score2 = result2['freshnessScore'];
      
      bool image1Fresher = score1 > score2;
      double difference = (score1 - score2).abs();

      return {
        'score1': score1,
        'score2': score2,
        'verdict': _getComparisonVerdict(image1Fresher, difference),
      };

    } catch (e) {
      return {'error': 'Comparison failed: $e'};
    }
  }

  double _calculateBrightness(img.Image image) {
    double totalBrightness = 0;
    int pixelCount = image.width * image.height;

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixelSafe(x, y);
        double brightness = (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b);
        totalBrightness += brightness;
      }
    }
    return (totalBrightness / pixelCount) / 255.0 * 100;
  }

  double _calculateColorfulness(img.Image image) {
    List<double> rValues = [];
    List<double> gValues = [];
    List<double> bValues = [];
    
    // Sample every 3rd pixel for efficiency while maintaining accuracy
    for (int y = 0; y < image.height; y += 2) {
      for (int x = 0; x < image.width; x += 2) {
        final pixel = image.getPixelSafe(x, y);
        rValues.add(pixel.r.toDouble());
        gValues.add(pixel.g.toDouble());
        bValues.add(pixel.b.toDouble());
      }
    }

    double rStd = _calculateStandardDeviation(rValues);
    double gStd = _calculateStandardDeviation(gValues);
    double bStd = _calculateStandardDeviation(bValues);
    
    // Add color variance calculation for more accuracy
    double rMean = rValues.reduce((a, b) => a + b) / rValues.length;
    double gMean = gValues.reduce((a, b) => a + b) / gValues.length;
    double bMean = bValues.reduce((a, b) => a + b) / bValues.length;
    
    // Fresh produce typically has good color separation and variance
    double colorSeparation = ((rMean - gMean).abs() + (gMean - bMean).abs() + (bMean - rMean).abs()) / 3;
    
    return ((rStd + gStd + bStd) / 3 / 255 * 100 + colorSeparation / 255 * 50) / 1.5;
  }

  double _calculateSharpness(img.Image image) {
    int edgeCount = 0;
    int totalPixels = 0;

    for (int y = 1; y < image.height - 1; y++) {
      for (int x = 1; x < image.width - 1; x++) {
        final currentPixel = image.getPixelSafe(x, y);
        final rightPixel = image.getPixelSafe(x + 1, y);
        final bottomPixel = image.getPixelSafe(x, y + 1);

        int currentGray = _getGrayValue(currentPixel);
        int rightGray = _getGrayValue(rightPixel);
        int bottomGray = _getGrayValue(bottomPixel);

        int edgeStrength = ((currentGray - rightGray).abs() + (currentGray - bottomGray).abs());
        
        if (edgeStrength > 30) edgeCount++;
        totalPixels++;
      }
    }
    return totalPixels > 0 ? (edgeCount / totalPixels) * 100 : 0;
  }

  double _calculateGreenness(img.Image image) {
    int greenPixels = 0;
    int totalPixels = image.width * image.height;

    for (int y = 0; y < image.height; y++) {
      for (int x = 0; x < image.width; x++) {
        final pixel = image.getPixelSafe(x, y);
        if (pixel.g > pixel.r && pixel.g > pixel.b && pixel.g > 100) {
          greenPixels++;
        }
      }
    }
    return (greenPixels / totalPixels) * 100;
  }

  int _getGrayValue(dynamic pixel) {
    return ((pixel.r + pixel.g + pixel.b) / 3).round();
  }

  double _calculateStandardDeviation(List<double> values) {
    if (values.isEmpty) return 0;
    double mean = values.reduce((a, b) => a + b) / values.length;
    double variance = values.map((x) => pow(x - mean, 2)).reduce((a, b) => a + b) / values.length;
    return sqrt(variance);
  }

  double _calculateFreshnessScore(double brightness, double colorfulness, double sharpness, double greenness) {
    // More realistic weighting - colorfulness is most important for freshness
    double baseScore = (colorfulness * 0.45) + (brightness * 0.25) + (sharpness * 0.20) + (greenness * 0.10);
    
    // More conservative bonuses and penalties
    double adjustedScore = baseScore;
    
    // Fresh produce should be vibrant and well-lit
    if (colorfulness > 65 && brightness > 50) adjustedScore += 5;
    
    // Sharp, clear images get small bonus (good quality photo)
    if (sharpness > 50) adjustedScore += 3;
    
    // Green vegetables bonus, but not too much
    if (greenness > 30) adjustedScore += 4;
    
    // Penalize dark, dull images more heavily (likely old/bad lighting)
    if (brightness < 35) adjustedScore -= 8;
    if (colorfulness < 25) adjustedScore -= 10;
    
    // Very dull AND dark images are likely spoiled
    if (brightness < 30 && colorfulness < 20) adjustedScore -= 5;
    
    // Don't give extreme scores - real world is more nuanced
    return adjustedScore.clamp(25, 85);
  }

  String _getRecommendation(double score) {
    if (score >= 75) return "Very fresh - excellent quality";
    if (score >= 65) return "Fresh - good to eat";
    if (score >= 50) return "Moderately fresh - consume soon";
    if (score >= 35) return "Quality declining - use quickly";
    return "Poor quality - check carefully";
  }

  String _getComparisonVerdict(bool image1Fresher, double difference) {
    String winner = image1Fresher ? "First" : "Second";
    if (difference > 15) return "$winner image appears fresher";
    if (difference > 8) return "$winner image seems slightly fresher";
    if (difference > 3) return "$winner image may be fresher";
    return "Both images appear similar in freshness";
  }
}