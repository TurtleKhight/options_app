import 'package:flutter/material.dart';
import 'package:options_app/homePage.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData.light(), // optional light theme
      darkTheme: ThemeData.dark(), // the dark theme
      themeMode: ThemeMode.dark, // force dark mode
      initialRoute: '/homepage',
      routes: {'/homepage': (context) => HomePage()},
    );
  }
}

// ######## Some Resources
// https://www.reddit.com/r/algotrading/comments/1et9k3v/where_do_you_get_your_data_for_backtesting_from/
// https://finnhub.io/pricing
// https://www.alphavantage.co/#about
// https://www.dukascopy.com/swiss/english/home/
// https://www.simfin.com/en/financial-analytics/
