import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:options_app/StocksPage.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // TODO: get from saved file
  DateTime asOf = DateTime.now();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Home Page")),
      body: Column(
        children: [
          Row(
            children: [
              Center(
                child: Text(
                  "As Of Date: ${DateFormat("yyyy-MM-dd").format(asOf)}",
                ),
              ),
              IconButton(
                icon: const Icon(Icons.calendar_today),
                onPressed: () async {
                  final DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: asOf,
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );

                  if (picked != null) {
                    setState(() {
                      asOf = picked;
                    });
                  }
                },
              ),
            ],
          ),
          SearchAnchor(
            builder: (BuildContext context, SearchController controller) {
              return SearchBar(
                padding: const WidgetStatePropertyAll<EdgeInsets>(
                  EdgeInsets.symmetric(horizontal: 16.0),
                ),
                onSubmitted: (text) {
                  _submit(text);
                },
              );
            },
            suggestionsBuilder:
                (BuildContext context, SearchController controller) {
                  return [];
                },
          ),
        ],
      ),
    );
  }

  void _submit(String text) {
    if (text.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            StocksPage(ticker: text.toUpperCase(), asOf: asOf),
      ),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: asOf,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        asOf = picked;
      });
    }
  }
}
