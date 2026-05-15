import 'dart:io';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../../services/ocr_service.dart';
import '../../../core/utils/parser_utils.dart';
import '../../../core/utils/image_utils.dart';
import '../../../data/models/card_details.dart';
import '../../../data/models/bank_details.dart';

enum ScanType { card, passbook }

class ScannerController extends GetxController {
  final OCRService _ocrService = OCRService();
  final ImagePicker _imagePicker = ImagePicker();

  var isLoading = false.obs;
  var imagePath = ''.obs;
  var isCardNumberMasked = true.obs;
  
  var cardDetails = Rxn<CardDetails>();
  var bankDetails = Rxn<BankDetails>();

  void toggleMasking() => isCardNumberMasked.toggle();

  Future<void> pickImage(ImageSource source, ScanType type) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        isLoading.value = true;
        // Fix orientation before OCR
        final fixedFile = await ImageUtils.fixOrientation(File(pickedFile.path));
        imagePath.value = fixedFile.path;
        await _processImage(fixedFile.path, type);
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to pick image: $e');
      isLoading.value = false;
    }
  }

  Future<void> _processImage(String path, ScanType type) async {
    isLoading.value = true;
    cardDetails.value = null;
    bankDetails.value = null;

    try {
      final String rawText = await _ocrService.extractText(path);

      // Log raw text for debugging - line by line to avoid truncation
      print('--- RAW OCR TEXT START ---');
      for (var line in rawText.split('\n')) {
        print(line);
      }
      print('--- RAW OCR TEXT END ---');

      if (type == ScanType.card) {
        final details = ParserUtils.parseCard(rawText);
        cardDetails.value = details;
        print('--- PARSED CARD DETAILS ---');
        print(details.toString());

        if (details.cardNumber == null) {
          Get.snackbar('Alert', 'Could not detect a valid card number.');
        }
      } else {
        final details = ParserUtils.parsePassbook(rawText);
        bankDetails.value = details;
        print('--- PARSED BANK DETAILS ---');
        print(details.toString());

        if (details.accountNumber == null) {
          Get.snackbar('Alert', 'Could not detect account details.');
        }
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to process image: $e');
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _ocrService.dispose();
    super.onClose();
  }
}
