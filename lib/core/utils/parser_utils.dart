import '../../data/models/bank_details.dart';
import '../../data/models/card_details.dart';

class ParserUtils {
  /// Validates a card number using the Luhn Algorithm.
  static bool isValidCard(String cardNumber) {
    String cleanNumber = cardNumber.replaceAll(RegExp(r'\s+|-'), '');
    if (cleanNumber.isEmpty || !RegExp(r'^\d+$').hasMatch(cleanNumber)) {
      return false;
    }

    int sum = 0;
    bool shouldDouble = false;

    // Iterate from right to left
    for (int i = cleanNumber.length - 1; i >= 0; i--) {
      int digit = int.parse(cleanNumber[i]);

      if (shouldDouble) {
        digit *= 2;
        if (digit > 9) {
          digit -= 9;
        }
      }

      sum += digit;
      shouldDouble = !shouldDouble;
    }

    return (sum % 10 == 0);
  }

  /// Parses raw text to extract Credit/Debit Card details.
  /// Mandatory: No library for parsing.
  static CardDetails parseCard(String rawText) {
    // Normalize text: replace O with 0 and I with 1 (common OCR misreads)
    String normalizedText = rawText.toUpperCase()
        .replaceAll('O', '0')
        .replaceAll('I', '1');

    String? cardNumber;
    String? expiryDate;
    String? cardHolderName;

    // 1. Extract Card Number
    final cardRegex = RegExp(r'\b(?:\d[ -]*?){13,19}\b');
    Iterable<Match> cardMatches = cardRegex.allMatches(normalizedText);
    
    for (var match in cardMatches) {
      String potentialNumber = match.group(0)!.replaceAll(RegExp(r'[ -]'), '');
      bool isValid = isValidCard(potentialNumber);
      print('Checking potential card number: $potentialNumber - Valid: $isValid');
      if (isValid) {
        cardNumber = potentialNumber;
        break;
      }
    }

    // 2. Extract Expiry Date
    // Detect formats: 12/25, 12-25, 1225
    // Heuristic: Avoid matching parts of the card number
    String textForExpiry = normalizedText;
    if (cardNumber != null) {
      // Create a masked version of the text where the card number is replaced to avoid false matches
      textForExpiry = normalizedText.replaceAll(cardNumber, 'CARDNUMBER');
      // Also replace formatted card number
      final cardRegexFormatted = RegExp(r'\b(?:\d[ -]*?){13,19}\b');
      textForExpiry = textForExpiry.replaceAll(cardRegexFormatted, 'CARDNUMBER');
    }

    final expiryRegex = RegExp(r'\b(0[1-9]|1[0-2])[/-]?([2-9][0-9])\b');
    final expiryMatches = expiryRegex.allMatches(textForExpiry);
    
    List<Map<String, dynamic>> foundDates = [];
    
    for (var match in expiryMatches) {
      int month = int.parse(match.group(1)!);
      int year = int.parse(match.group(2)!);
      
      // Basic check: expiry year usually between 23 and 45
      if (year >= 23 && year <= 45) {
        foundDates.add({
          'month': month,
          'year': year,
          'full': "${match.group(1)}/${match.group(2)}"
        });
      }
    }

    if (foundDates.isNotEmpty) {
      print('Found potential dates: ${foundDates.map((d) => d['full']).toList()}');
      // Sort dates by year then month to pick the latest (Valid Till)
      foundDates.sort((a, b) {
        if (a['year'] != b['year']) {
          return a['year']!.compareTo(b['year']!);
        }
        return a['month']!.compareTo(b['month']!);
      });
      
      expiryDate = foundDates.last['full'];
      print('Selected expiry date (latest): $expiryDate');
    }

    // 3. Extract Card Holder Name
    List<String> lines = rawText.split('\n');
    for (String line in lines) {
      String trimmedLine = line.trim();
      if (trimmedLine.isEmpty) continue;
      
      String upperLine = trimmedLine.toUpperCase();
      if (!RegExp(r'\d').hasMatch(trimmedLine) && 
          trimmedLine.length > 5 && 
          trimmedLine == upperLine &&
          !upperLine.contains('VALID') &&
          !upperLine.contains('THRU') &&
          !upperLine.contains('EXP') &&
          !upperLine.contains('VISA') &&
          !upperLine.contains('MASTERCARD') &&
          !upperLine.contains('CARD') &&
          !upperLine.contains('BANK')) {
        cardHolderName = trimmedLine;
        break;
      }
    }

    return CardDetails(
      cardNumber: cardNumber,
      expiryDate: expiryDate,
      cardHolderName: cardHolderName,
      rawText: rawText,
    );
  }

  /// Parses raw text to extract Bank Passbook details.
  static BankDetails parsePassbook(String rawText) {
    final lines = _cleanBankLines(rawText);
    
    final accountNumber = _extractAccountNumber(lines);
    final ifsc = _extractIFSC(lines);
    final name = _extractBankName(lines);

    return BankDetails(
      accountHolderName: name,
      accountNumber: accountNumber,
      ifscCode: ifsc,
      rawText: rawText,
    );
  }

  // ─── Preprocessing ────────────────────────────────────────────────────────

  static List<String> _cleanBankLines(String raw) {
    return raw
        .split('\n')
        .map((l) => l
            .replaceAll(RegExp(r'I/flutter\s*\(\d+\):\s*'), '') // strip log prefix
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim())
        .where((l) => l.isNotEmpty)
        .toList();
  }

  // ─── Account Number ───────────────────────────────────────────────────────

  static String? _extractAccountNumber(List<String> lines) {
    // Pattern: value line is ABOVE the label line (OCR column order)
    for (int i = 0; i < lines.length; i++) {
      if (_isAccountLabel(lines[i])) {
        // Check line ABOVE (value before label)
        if (i > 0) {
          final candidate = _extractBankDigits(lines[i - 1]);
          if (candidate != null) return candidate;
        }
        // Check SAME line (e.g., "Account Number: 29500100014360")
        final inline = _extractBankDigits(lines[i]);
        if (inline != null) return inline;
        // Check line BELOW (label before value)
        if (i < lines.length - 1) {
          final candidate = _extractBankDigits(lines[i + 1]);
          if (candidate != null) return candidate;
        }
      }
    }

    // Fallback: scan all lines for a standalone 11–18 digit sequence
    for (final line in lines) {
      final match = RegExp(r'\b(\d{11,18})\b').firstMatch(line);
      if (match != null) return match.group(1);
    }
    return null;
  }

  static bool _isAccountLabel(String line) {
    // Handles OCR typos: Arcount, Accaunt, A/c No, etc.
    // Exclude general headers like "ACCOUNT PARTICULARS"
    final upper = line.toUpperCase();
    if (upper.contains('PARTICULARS') || upper.contains('STATEMENT')) return false;

    return RegExp(
      r'a[rc]{1,2}[oc]?u?[nm]t\s*(num|no|number|#)?',
      caseSensitive: false,
    ).hasMatch(line);
  }

  static String? _extractBankDigits(String line) {
    final upper = line.toUpperCase();
    if (upper.contains('MICR') || upper.contains('IFSC') || upper.contains('CODE')) return null;

    final clean = line.replaceAll(' ', '');
    final match = RegExp(r'\b(\d{9,18})\b').firstMatch(clean);
    return match?.group(1);
  }

  // ─── IFSC Code ────────────────────────────────────────────────────────────

  static String? _extractIFSC(List<String> lines) {
    for (final line in lines) {
      // Allow 'O' in place of '0' at position 5 (common OCR error)
      final match = RegExp(
        r'\b([A-Z]{4}[0O][A-Z0-9]{6})\b',
        caseSensitive: false,
      ).firstMatch(line);

      if (match != null) {
        String ifsc = match.group(1)!.toUpperCase();
        // Force 5th character to be digit '0', not letter 'O'
        ifsc = ifsc.substring(0, 4) + '0' + ifsc.substring(5);
        return ifsc;
      }
    }
    return null;
  }

  // ─── Account Holder Name ──────────────────────────────────────────────────

  static String? _extractBankName(List<String> lines) {
    // 1. Label-based search with increased range (handles column layouts)
    for (int i = 0; i < lines.length; i++) {
      if (_isBankNameLabel(lines[i])) {
        // Check current line
        final self = _parseBankNameLine(lines[i]);
        if (self != null) return self;

        final inline = _parseBankNameFromLabeled(lines[i]);
        if (inline != null) return inline;

        // Search in a wider range (up to 5 lines above/below)
        for (int offset = 1; offset <= 5; offset++) {
          if (i - offset >= 0) {
            final above = _parseBankNameLine(lines[i - offset]);
            if (above != null) return above;
          }
          if (i + offset < lines.length) {
            final below = _parseBankNameLine(lines[i + offset]);
            if (below != null) return below;
          }
        }
      }
    }

    // 2. Global fallback: Find the first line that looks strongly like a name
    // and isn't a known label or noisy line.
    for (final line in lines) {
      final candidate = _parseBankNameLine(line);
      if (candidate != null) {
        // Ensure it's not a known label misread
        final upper = line.toUpperCase();
        if (!upper.contains('BRANCH') && !upper.contains('ADDRESS') && !upper.contains('BANK')) {
          return candidate;
        }
      }
    }
    
    return null;
  }

  static bool _isBankNameLabel(String line) {
    final upper = line.toUpperCase();
    // Exclude branch details which often contain 'Name' or 'Address'
    if (upper.contains('BRANCH')) return false;

    return RegExp(
      r'a[rc]{1,2}[oc]?u?[nm]t\s*name|account\s*holder|a/?c\s*name|beneficiary|mr\.?|mrs\.?|ms\.?|miss|dr\.?|nrs\.?',
      caseSensitive: false,
    ).hasMatch(line);
  }

  /// Extract name from a line that contains ONLY the name (or name with title)
  static String? _parseBankNameLine(String line) {
    final trimmed = line.trim();
    final upper = trimmed.toUpperCase();
    
    // Explicitly exclude common labels and noise that might match the name pattern
    if (upper.contains('ACCOUNT') || 
        upper.contains('NAME') || 
        upper.contains('HOLDER') || 
        upper.contains('IFSC') ||
        upper.contains('NOMINEE') ||
        upper.contains('OFFICIAL') ||
        upper.contains('A/C') ||
        upper.contains('BRANCH') ||
        upper.contains('ADDRESS') ||
        upper.contains('PHONE') ||
        upper.contains('EMAIL') ||
        upper.contains('DATE') ||
        upper.contains('MICR') ||
        upper.contains(' ID') ||
        upper.contains('PAGE') ||
        upper.contains('SOCIETY') ||
        upper.contains('ROAD') ||
        upper.contains('BUNGALOW') ||
        upper.contains(' NEAR') ||
        upper.contains('OPP') ||
        upper.contains('FLAT') ||
        upper.contains('PLOT') ||
        upper.contains('STREET') ||
        upper.contains('STATE') ||
        upper.contains('INDIA')) {
      return null;
    }

    // Allow common titles at the beginning (including OCR errors like NRS)
    final titlePattern = r'(?:MR\.?|MRS\.?|MS\.?|MISS|DR\.?|NRS\.?|NANE\.?)\s*';
    // Names can contain letters, spaces, dots (for initials), and apostrophes
    final namePattern = r"[A-Za-z\.\']+(?: [A-Za-z\.\']+){1,4}";
    
    if (RegExp('^(?:$titlePattern)?$namePattern\$', caseSensitive: false).hasMatch(trimmed)) {
      final words = trimmed.split(' ');
      
      // Preference: Names in passbooks are almost always in ALL CAPS
      // If it's not all caps and not a title match, we be more skeptical
      bool isAllCaps = trimmed == upper;
      bool hasTitle = RegExp('^$titlePattern', caseSensitive: false).hasMatch(trimmed);

      if (words.length >= 2 && (isAllCaps || hasTitle)) {
        return _fixOcrName(trimmed);
      }
    }
    return null;
  }

  /// Extract name from "Account Name : Ravi Kumar" style line
  static String? _parseBankNameFromLabeled(String line) {
    final match = RegExp(
      r'(?:name|holder)\s*[:\-]?\s*([A-Za-z]+(?: [A-Za-z]+){1,5})',
      caseSensitive: false,
    ).firstMatch(line);
    return match != null ? _fixOcrName(match.group(1)!) : null;
  }

  /// Normalize casing and trim spaces
  static String _fixOcrName(String name) {
    return name
        .trim()
        .split(' ')
        .map((w) => w.isEmpty
            ? ''
            : w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }
}


