import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../controllers/scanner_controller.dart';

class ScannerView extends StatelessWidget {
  final ScanType type;
  const ScannerView({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ScannerController());

    return Scaffold(
      appBar: AppBar(
        title: Text(type == ScanType.card ? 'Scan Card' : 'Scan Passbook'),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: EdgeInsets.all(24.w),
          child: Column(
            children: [
              _buildImagePreview(controller),
              SizedBox(height: 32.h),
              if (controller.imagePath.isEmpty)
                _buildActionButtons(controller)
              else
                _buildResults(controller),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildImagePreview(ScannerController controller) {
    return Container(
      width: double.infinity,
      height: 200.h,
      decoration: BoxDecoration(
        color: Get.theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(20.r),
        image: controller.imagePath.isNotEmpty
            ? DecorationImage(
                image: FileImage(File(controller.imagePath.value)),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: controller.imagePath.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    type == ScanType.card ? Icons.credit_card : Icons.account_balance_wallet,
                    size: 64.sp,
                    color: Get.theme.colorScheme.onSurfaceVariant,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'No image captured',
                    style: TextStyle(color: Get.theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildActionButtons(ScannerController controller) {
    return Column(
      children: [
        ElevatedButton.icon(
          onPressed: () => controller.pickImage(ImageSource.camera, type),
          icon: const Icon(Icons.camera_alt),
          label: const Text('Open Camera'),
          style: ElevatedButton.styleFrom(
            minimumSize: Size(double.infinity, 56.h),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
          ),
        ),
        SizedBox(height: 16.h),
        OutlinedButton.icon(
          onPressed: () => controller.pickImage(ImageSource.gallery, type),
          icon: const Icon(Icons.photo_library),
          label: const Text('Upload from Gallery'),
          style: OutlinedButton.styleFrom(
            minimumSize: Size(double.infinity, 56.h),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
          ),
        ),
      ],
    );
  }

  Widget _buildResults(ScannerController controller) {
    if (type == ScanType.card) {
      final details = controller.cardDetails.value;
      if (details == null) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildResultItem(
            'Card Number',
            controller.isCardNumberMasked.value 
                ? (details.maskedCardNumber) 
                : (details.cardNumber ?? 'Not found'),
            isError: details.cardNumber == null,
            trailing: details.cardNumber != null 
                ? IconButton(
                    icon: Icon(
                      controller.isCardNumberMasked.value 
                          ? Icons.visibility_off_outlined 
                          : Icons.visibility_outlined,
                      size: 20.sp,
                    ),
                    onPressed: controller.toggleMasking,
                  ) 
                : null,
          ),
          _buildResultItem('Expiry Date', details.expiryDate ?? 'Not found', isError: details.expiryDate == null),
          _buildResultItem('Holder Name', details.cardHolderName ?? 'Not found', isError: details.cardHolderName == null),
          SizedBox(height: 32.h),
          _buildActionButtons(controller),
        ],
      );
    } else {
      final details = controller.bankDetails.value;
      if (details == null) return const SizedBox.shrink();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildResultItem('Holder Name', details.accountHolderName ?? 'Not found', isError: details.accountHolderName == null),
          _buildResultItem('Account Number', details.accountNumber ?? 'Not found', isError: details.accountNumber == null),
          _buildResultItem('IFSC Code', details.ifscCode ?? 'Not found', isError: details.ifscCode == null),
          SizedBox(height: 32.h),
          _buildActionButtons(controller),
        ],
      );
    }
  }

  Widget _buildResultItem(String label, String value, {bool isError = false, Widget? trailing}) {
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: isError ? Colors.red.withOpacity(0.05) : Get.theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isError ? Colors.red.withOpacity(0.3) : Get.theme.colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Get.theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: isError ? Colors.red : Get.theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null)
            trailing
          else if (isError)
            Icon(Icons.error_outline, color: Colors.red, size: 20.sp)
          else
            Icon(Icons.check_circle_outline, color: Colors.green, size: 20.sp),
        ],
      ),
    );
  }
}
