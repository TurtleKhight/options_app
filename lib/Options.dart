import 'package:intl/intl.dart';

enum OptionType { call, put }

OptionType parseOptionType(String raw) {
  switch (raw.toLowerCase()) {
    case 'c':
    case 'call':
      return OptionType.call;
    case 'p':
    case 'put':
      return OptionType.put;
    default:
      throw ArgumentError('Unknown option type: $raw');
  }
}

class Option {
  final String code;
  final String ticker;
  final DateTime expiration;
  final OptionType type;
  final double strikePrice;

  Option({
    required this.code,
    required this.ticker,
    required this.expiration,
    required this.type,
    required this.strikePrice,
  });

  Option.empty()
    : code = 'UNDEFINED',
      ticker = 'UNDEFINED',
      expiration = DateTime.fromMillisecondsSinceEpoch(0),
      type = OptionType.call,
      strikePrice = 0.0;

  factory Option.fromCode(String code) {
    // Example format: "O:HOOD250815P00046000" or "O:SPY250815P00046000"
    int idx = 0;
    while (idx < code.length && int.tryParse(code[idx]) == null) {
      idx++;
    }
    int start = 2; // is the '0:' from '0:HOOD250815P00046000'
    final String ticker = code.substring(start, idx);
    final int year = int.parse(code.substring(idx, idx += 2)) + 2000;
    final int month = int.parse(code.substring(idx, idx += 2));
    final int day = int.parse(code.substring(idx, idx += 2));
    final DateTime expiration = DateTime(year, month, day);

    // final String date = code.substring(idx, idx += 6);
    // print(date);
    // final DateTime expiration = DateFormat('yyMMdd').parse(date);

    final OptionType type = parseOptionType(code.substring(idx, idx += 1));
    final double strikePrice =
        double.parse(code.substring(idx, idx += 7)) / 100.0;
    return Option(
      code: code,
      ticker: ticker,
      expiration: expiration,
      type: type,
      strikePrice: strikePrice,
    );
  }

  factory Option.fromMassiveJson(Map<String, dynamic> json) {
    final OptionType type = parseOptionType(json['contract_type']);
    final DateTime expiration = DateFormat(
      "yyyy-MM-dd",
    ).parse(json['expiration_date']);
    return Option(
      code: json['ticker'],
      ticker: json['underlying_ticker'],
      expiration: expiration,
      type: type,
      strikePrice: json['strike_price'].toDouble(),
    );
  }

  void printDetails() {
    print("code:        $code");
    print("ticker:      $ticker");
    print("ty:          $type");
    print("expiration:  ${expiration.toString()}");
    print("strikePrice: \$${strikePrice.toStringAsFixed(2)}");
  }
}
