import 'dart:io';
import 'package:image/image.dart' as img;

class ImageUtils {
  /// Auto-rotates image based on EXIF orientation tag and normalizes it.
  static Future<File> fixOrientation(File imageFile) async {
    final bytes = await imageFile.readAsBytes();
    img.Image? image = img.decodeImage(bytes);
    if (image == null) return imageFile;

    // Get orientation from EXIF
    int orientationValue = 1;
    final ifd0 = image.exif.imageIfd;
    final orientationTag = ifd0[0x0112]; // 0x0112 is Orientation
    if (orientationTag != null) {
      orientationValue = orientationTag.toInt();
    }

    String orientationDesc = 'Normal';
    switch (orientationValue) {
      case 1:
        orientationDesc = 'Normal';
        break;
      case 3:
        orientationDesc = 'Rotate 180';
        break;
      case 6:
        orientationDesc = 'Landscape Left (Rotate 90 CW)';
        break;
      case 8:
        orientationDesc = 'Landscape Right (Rotate 90 CCW)';
        break;
      default:
        orientationDesc = 'Unknown ($orientationValue)';
        break;
    }

    print(
        'Original Image: ${image.width}x${image.height}, Orientation: $orientationDesc');

    // img.bakeOrientation(image) applies EXIF rotation to the pixel data
    // and resets the orientation tag to 1 (normal).
    image = img.bakeOrientation(image);

    // Force landscape if the image is portrait (height > width)
    // This ensures data is read row-wise from left to right consistently
    if (image.height > image.width) {
      print('Converting portrait to landscape for consistent OCR...');
      image = img.copyRotate(image, angle: 270);
    }

    print('Final Normalized Image: ${image.width}x${image.height}');

    final fixedBytes = img.encodeJpg(image, quality: 90);
    final fixedFile = File('${imageFile.path}_fixed.jpg');
    await fixedFile.writeAsBytes(fixedBytes);
    return fixedFile;
  }
}
