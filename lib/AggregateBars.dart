class AggregateBar {
  int timeStamp;

  int volume;

  double high;
  double low;
  double open;
  double close;

  AggregateBar({
    required this.timeStamp,
    required this.volume,
    required this.high,
    required this.low,
    required this.open,
    required this.close,
  });

  factory AggregateBar.fromMassiveJson(Map<String, dynamic> json) {
    return AggregateBar(
      timeStamp: json['t'].toInt(),
      volume: json['v'].toInt(),
      high: json['h'].toDouble(),
      low: json['l'].toDouble(),
      open: json['o'].toDouble(),
      close: json['c'].toDouble(),
    );
  }

  factory AggregateBar.fromAlphaVintageCSV(List<dynamic> csv) {
    final date = DateTime.parse(csv[0]);
    final millis = date.millisecondsSinceEpoch;

    print(millis);
    return AggregateBar(
      timeStamp: millis,
      close: csv[1].toDouble(),
      high: csv[2].toDouble(),
      low: csv[3].toDouble(),
      open: csv[4].toDouble(),
      volume: csv[5].toInt(),
    );
  }

  DateTime dateTime() {
    return DateTime.fromMillisecondsSinceEpoch(timeStamp);
  }
}
