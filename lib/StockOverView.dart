import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class StockOverview {
  final String? ticker;
  final String? title;
  final String? desc;
  final String? currency;
  final String? homePageUrl;
  final double? marketCap;

  StockOverview({
    this.ticker,
    this.title,
    this.desc,
    this.currency,
    this.homePageUrl,
    this.marketCap,
  });

  factory StockOverview.fromMassiveJson(Map<String, dynamic> json) {
    return StockOverview(
      ticker: json['ticker'] as String?,
      title: json['name'] as String?,
      desc: json['description'] as String?,
      currency: (json['currency_name'] as String?)?.toUpperCase(),
      homePageUrl: json['homepage_url'] as String?,
      marketCap: (json['market_cap'] as num?)?.toDouble(),
    );
  }

  Widget widget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (ticker != null)
          Text("Ticker: $ticker")
        else
          const Text("Ticker: —"),

        if (title != null) Text("Title: $title") else const Text("Title: —"),

        if (desc != null) Text("Desc: $desc") else const Text("Desc: —"),

        if (homePageUrl != null)
          InkWell(
            onTap: () => launchUrl(Uri.parse(homePageUrl!)),
            child: Text(
              homePageUrl!,
              style: const TextStyle(color: Colors.blue),
            ),
          )
        else
          const Text("Url: —"),

        if (marketCap != null && currency != null)
          Text(
            "Market Cap ${NumberFormat.compact().format(marketCap)} $currency",
          )
        else
          const Text("Market Cap —"),
      ],
    );
  }
}

void _openUrl(String url) async {
  final uri = Uri.parse(url);

  if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
    throw Exception('Could not launch $url');
  }
}
