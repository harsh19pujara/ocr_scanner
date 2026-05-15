class CardDetails {
  final String? cardNumber;
  final String? expiryDate;
  final String? cardHolderName;
  final String? rawText;

  CardDetails({
    this.cardNumber,
    this.expiryDate,
    this.cardHolderName,
    this.rawText,
  });

  String get maskedCardNumber {
    if (cardNumber == null || cardNumber!.length < 4) return 'XXXX XXXX XXXX XXXX';
    final cleanNumber = cardNumber!.replaceAll(RegExp(r'\s+'), '');
    if (cleanNumber.length < 4) return cardNumber!;
    final lastFour = cleanNumber.substring(cleanNumber.length - 4);
    return 'XXXX XXXX XXXX $lastFour';
  }

  @override
  String toString() {
    return 'CardDetails(cardNumber: $cardNumber, expiryDate: $expiryDate, cardHolderName: $cardHolderName)';
  }
}
