# Vastraa OCR Scanner

A premium Flutter application designed for high-accuracy OCR extraction from Credit/Debit Cards and Bank Passbooks. The app uses Google ML Kit for text recognition combined with advanced manual parsing heuristics to extract structured data without relying on external document-parsing libraries.

## 📋 Prerequisites

To run this project, ensure you have the following versions installed:

*   **Flutter SDK**: `3.24.0` or higher
*   **Dart SDK**: `3.5.3` or higher
*   **Android Development**:
    *   `compileSdk`: `35`
    *   `minSdk`: `21`
    *   `Java Version`: `Java 17` or higher
*   **iOS Development**:
    *   `iOS Deployment Target`: `13.0` or higher

## 🚀 Steps to Run the Project

1.  **Clone the Repository**:
    ```bash
    git clone https://github.com/harsh19pujara/ocr_scanner.git
    cd ocr_scanner
    ```
2.  **Install Dependencies**:
    ```bash
    flutter pub get
    ```
3.  **Run the Application**:
    *   For the best experience, run on a **Physical Device** (Android or iOS) to test camera and OCR features.
    ```bash
    flutter run
    ```
4.  **Run Unit Tests**:
    ```bash
    flutter test test/parser_test.dart
    ```

## 🛠 Libraries Used

*   **Core Logic**:
    *   `google_mlkit_text_recognition`: Powering the raw text extraction.
    *   `image`: Used for advanced image orientation normalization (fixing EXIF and forcing landscape).
*   **State Management & Navigation**:
    *   `get`: Provides a reactive and clean architecture.
*   **UI/UX**:
    *   `flutter_screenutil`: For responsive design across various device sizes.
    *   `google_fonts`: For premium typography (Inter/Outfit).
    *   `image_picker`: For seamless gallery and camera access.

## 🧠 Assumptions Made

*   **Document Layouts**: Assumed that bank passbooks follow common Indian banking label patterns (e.g., "Account No.", "IFSC", "A/c Name").
*   **Card Validation**: Assumed all valid credit/debit cards must pass the **Luhn Algorithm** check.
*   **Text Orientation**: Assumed that forcing a landscape orientation significantly improves "row-wise" reading accuracy for structured documents.
*   **OCR Noise**: Assumed that common OCR errors occur (e.g., '0' as 'O', 'MRS' as 'NRS') and implemented fuzzy matching to correct them.

## ⏭ What was Skipped and Why

*   **Automatic Edge Detection (Auto-Crop)**: While useful, this was skipped to prioritize the **Core Algorithmic Parsing** requirement of the task. The app relies on the user to align the document reasonably within the frame.
*   **Backend Verification**: API-based verification of IFSC or Account Numbers was skipped because the requirement specifically asked for manual parsing logic within the app.
*   **Digital Card Scanning (NFC)**: NFC scanning was skipped in favor of pure OCR, as the primary objective was text recognition and custom parsing logic.

## ✨ Key Features

*   **Manual Parsing**: 100% custom regex and heuristic-based parsing for both cards and passbooks.
*   **Smart Date Selection**: Intelligently picks "Valid Till" (expiry) when multiple dates (e.g., Valid From) are found.
*   **Orientation Normalization**: Automatically rotates portrait images to landscape to ensure "left-to-right" data consistency.
*   **Premium UI**: Sleek dark-mode aesthetic with glassmorphism and micro-animations.
