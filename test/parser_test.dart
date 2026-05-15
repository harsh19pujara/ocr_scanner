import 'package:flutter_test/flutter_test.dart';
import 'package:ocr_scanner/core/utils/parser_utils.dart';

void main() {
  group('Luhn Algorithm Tests', () {
    test('Valid card numbers should return true', () {
      expect(ParserUtils.isValidCard('4532 0151 1283 0366'), true);
      expect(ParserUtils.isValidCard('49927398716'), true);
    });

    test('Invalid card numbers should return false', () {
      expect(ParserUtils.isValidCard('4532 0151 1283 0367'), false);
      expect(ParserUtils.isValidCard('abc'), false);
      expect(ParserUtils.isValidCard(''), false);
    });
  });

  group('Card Parser Tests', () {
    test('Should extract card number and expiry correctly', () {
      const rawText = '''
        VISA
        BANK OF AMERICA
        4532 0151 1283 0366
        VALID THRU 12/25
        JOHN DOE
      ''';
      final details = ParserUtils.parseCard(rawText);
      expect(details.cardNumber, '4532015112830366');
      expect(details.expiryDate, '12/25');
      expect(details.cardHolderName, 'JOHN DOE');
    });

    test('Should handle inconsistent spacing and OCR misreads', () {
      const rawText = '''
        4532-0151-1283-0366
        EXP 12-25
        0123 4567
      ''';
      final details = ParserUtils.parseCard(rawText);
      expect(details.cardNumber, '4532015112830366');
      expect(details.expiryDate, '12/25');
    });

    test('Should pick the later date when two dates are present (Valid From vs Valid Till)', () {
      const rawText = '''
        VALID FROM 01/22
        VALID THRU 12/25
        4532 0151 1283 0366
      ''';
      final details = ParserUtils.parseCard(rawText);
      expect(details.expiryDate, '12/25');
    });
  });

  group('Passbook Parser Tests', () {
    test('Should extract account details and IFSC', () {
      const rawText = '''
        STATE BANK OF INDIA
        BRANCH: MUMBAI
        ACCOUNT NAME: JANE SMITH
        A/C NO: 123456789012
        IFSC: SBIN0001234
      ''';
      final details = ParserUtils.parsePassbook(rawText);
      expect(details.accountNumber, '123456789012');
      expect(details.ifscCode, 'SBIN0001234');
      expect(details.accountHolderName, 'Jane Smith');
    });

    test('Should detect IFSC even in noisy text', () {
      const rawText = '''
        Random text 12345
        SBIN0004321 more text
        Account 98765432101
      ''';
      final details = ParserUtils.parsePassbook(rawText);
      expect(details.ifscCode, 'SBIN0004321');
      expect(details.accountNumber, '98765432101');
    });

    test('Should detect name starting with Mr. even without label', () {
      const rawText = '''
        STATE BANK OF INDIA
        MR. JOHN DOE
        A/C: 123456789012
      ''';
      final details = ParserUtils.parsePassbook(rawText);
      expect(details.accountHolderName, 'Mr. John Doe');
    });

    test('Should handle complex PNB layout with MICR and NRS title', () {
      const rawText = '''
        punjab national bank
        MICR Code: 380024039
        IFSC Code:PUNBO497700
        Account No. : 4977000100016940
        NRS MEGHABEN HARIKRUSHNA PUJARA
        NOminee :Nane : HARIKRUSHNA PUJARA
      ''';
      final details = ParserUtils.parsePassbook(rawText);
      expect(details.accountNumber, '4977000100016940');
      expect(details.ifscCode, 'PUNB0497700');
      expect(details.accountHolderName, 'Nrs Meghaben Harikrushna Pujara');
    });

    test('Should handle Bank of Baroda layout and ignore Branch Address', () {
      const rawText = '''
        Bank of Baroda
        Branch Name
        BOPAL ROAD AHMEDABAD
        Branch Address
        URAI VIHAR SOCIETY BOPAL ROAD BOPAL AHMEDABAD
        Account Name
        PUJARA HARSH HARIKRUSHNA
        Account Number
        29500100014360
      ''';
      final details = ParserUtils.parsePassbook(rawText);
      expect(details.accountNumber, '29500100014360');
      expect(details.accountHolderName, 'Pujara Harsh Harikrushna');
    });
  });
}
