class BankDetails {
  final String? accountHolderName;
  final String? accountNumber;
  final String? ifscCode;
  final String? rawText;

  BankDetails({
    this.accountHolderName,
    this.accountNumber,
    this.ifscCode,
    this.rawText,
  });

  @override
  String toString() {
    return 'BankDetails(accountHolderName: $accountHolderName, accountNumber: $accountNumber, ifscCode: $ifscCode)';
  }
}
