import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OCRService {
  final TextRecognizer _textRecognizer =
      TextRecognizer(script: TextRecognitionScript.latin);

  Future<String> extractText(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final RecognizedText recognizedText =
        await _textRecognizer.processImage(inputImage);

    // Optional: Log blocks for even more granular debugging
    for (TextBlock block in recognizedText.blocks) {
      print('Detected block: ${block.text}');
    }

    String text = recognizedText.text;

    // We can also iterate through blocks/lines if we need more structure,
    // but for now, we'll return the full text for manual parsing.
    return text;
  }

  void dispose() {
    _textRecognizer.close();
  }
}
