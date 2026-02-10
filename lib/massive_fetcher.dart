import 'dart:convert';

import 'package:http/http.dart';
import 'package:options_app/StockOverView.dart';

import 'AggregateBars.dart';
import 'Options.dart';

const String MASSIVE_API_KEY = "REDACTED";
const String OPTION_CONTRACT_BASE =
    'https://api.massive.com/v3/reference/options/contracts';
const String OPTION_AGGREGATE_BARS_BASE =
    'https://api.massive.com/v2/aggs/ticker';

class FetchResult {
  final int status;
  final String statusDesc;
  final dynamic data;

  FetchResult({
    required this.status,
    required this.statusDesc,
    required this.data,
  });

  factory FetchResult.cancelled() {
    return FetchResult(status: 0, statusDesc: "CANCELLED", data: null);
  }

  @override
  String toString() {
    return '[$status] $statusDesc';
  }
}

class MassiveFetcher {
  bool _cancelled = false;

  Future<FetchResult> fetch(String url) async {
    // TODO: handle parse error
    final Uri uri = Uri.parse(url);
    while (true) {
      if (_cancelled) {
        return FetchResult.cancelled();
      }
      try {
        final Response response = await get(uri);
        if (_cancelled) {
          return FetchResult.cancelled();
        }
        if (response.statusCode == 200) {
          // Status: OK
          // TODO: handle parse error
          final dynamic data = jsonDecode(response.body);
          return FetchResult(
            status: response.statusCode,
            statusDesc: "OK: ${response.statusCode}",
            data: data,
          );
        } else if (response.statusCode == 429) {
          // Status: Too Many Requests
          // wait 10 seconds then try again
          print("waiting 10 seconds");
          await Future.delayed(Duration(seconds: 10));
        } else {
          return FetchResult(
            status: response.statusCode,
            statusDesc: "ERROR: ${response.statusCode}",
            data: null,
          );
        }
      } catch (e) {
        return FetchResult(status: 404, statusDesc: "ERROR: $e", data: null);
      }
    }
  }

  void cancel() {
    _cancelled = true;
    print("CANCELLED FETCHER");
  }
}

class MassiveContractFetcher {
  bool _cancelled = false;
  String ticker;
  String asOf;
  final MassiveFetcher _fetcher = MassiveFetcher();

  MassiveContractFetcher({required this.ticker, required this.asOf});

  Future<List<Option>> fetchOptions() async {
    // TODO: check if options are symmetrical
    // ex: only query calls and mirror the puts
    String nextUrl =
        '$OPTION_CONTRACT_BASE?limit=1000&underlying_ticker=$ticker&as_of=$asOf&apiKey=$MASSIVE_API_KEY';
    List<Option> output = [];
    while (true) {
      if (_cancelled) {
        print("RETURN CANCELLED PRE");
        return [];
      }
      final FetchResult fetchResult = await _fetcher.fetch(nextUrl);
      if (_cancelled) {
        print("RETURN CANCELLED POST");
        return [];
      }
      dynamic data = fetchResult.data;
      if (data == null) {
        break;
      }
      if (data['results'] == null) {
        break;
      }
      final List<dynamic> results = data['results'] as List;
      if (results.isEmpty) {
        break;
      }
      for (var result in results) {
        Option option = Option.fromCode(result['ticker']);
        output.add(option);
      }
      if (data['next_url'] != null) {
        nextUrl = '${data['next_url']}&apiKey=$MASSIVE_API_KEY';
      } else {
        break;
      }
    }
    return output;
  }

  void cancel() {
    _cancelled = true;
    _fetcher.cancel();
    print("CANCELLED CONTRACT");
  }
}

class MassiveContractAggBarsFetcher {
  bool _cancelled = false;
  String code;
  String start;
  String end;
  String timeBase;
  int timeBaseMultiplier;
  final MassiveFetcher _fetcher = MassiveFetcher();

  MassiveContractAggBarsFetcher({
    required this.code,
    required this.start,
    required this.end,
    required this.timeBase,
    required this.timeBaseMultiplier,
  });

  factory MassiveContractAggBarsFetcher.thisMonth(String code) {
    return MassiveContractAggBarsFetcher(
      code: code,
      start: "2026-01-01",
      end: "2027-01-01",
      timeBase: 'hour',
      timeBaseMultiplier: 3,
    );
  }

  Future<List<AggregateBar>> fetchAggregateBars() async {
    String nextUrl =
        '$OPTION_AGGREGATE_BARS_BASE/$code/range/$timeBaseMultiplier/$timeBase/$start/$end?limit=50000&apiKey=$MASSIVE_API_KEY';
    List<AggregateBar> output = [];
    while (true) {
      if (_cancelled) {
        print("RETURN CANCELLED PRE");
        return [];
      }
      final FetchResult fetchResult = await _fetcher.fetch(nextUrl);
      if (_cancelled) {
        print("RETURN CANCELLED POST");
        return [];
      }
      dynamic data = fetchResult.data;
      if (data == null) {
        break;
      }
      if (data['results'] == null) {
        break;
      }
      final List<dynamic> results = data['results'] as List;
      for (var result in results) {
        AggregateBar bar = AggregateBar.fromMassiveJson(result);
        output.add(bar);
      }
      if (data['next_url'] != null) {
        nextUrl = '${data['next_url']}&apiKey=$MASSIVE_API_KEY';
      } else {
        break;
      }
    }
    // await Future.delayed(Duration(seconds: 3));

    return output;
  }

  void cancel() {
    _cancelled = true;
    print("CANCELLED OPTION BARS");
  }
}

class MassiveOverviewFetcher {
  final String ticker;
  final MassiveFetcher _fetcher = MassiveFetcher();

  MassiveOverviewFetcher({required this.ticker});

  Future<StockOverview> fetchOverview() async {
    // TODO: check if options are symmetrical
    // ex: only query calls and mirror the puts
    String nextUrl =
        'https://api.massive.com/v3/reference/tickers/$ticker?apiKey=$MASSIVE_API_KEY';
    final FetchResult fetchResult = await _fetcher.fetch(nextUrl);

    dynamic data = fetchResult.data;
    if (data == null) {
      return StockOverview();
    }
    if (data['results'] == null) {
      return StockOverview();
    }
    if (data['results'] == null) {
      return StockOverview();
    }
    return StockOverview.fromMassiveJson(data['results']);
  }
}
