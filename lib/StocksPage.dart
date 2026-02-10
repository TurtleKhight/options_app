import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:options_app/AggregateBars.dart';
import 'package:options_app/StockOverView.dart';
import 'package:options_app/massive_fetcher.dart';

import 'AppColors.dart';

class StocksPage extends StatefulWidget {
  final String ticker;
  final DateTime asOf;
  const StocksPage({super.key, required this.ticker, required this.asOf});

  @override
  State<StocksPage> createState() => _StocksPageState();
}

class _StocksPageState extends State<StocksPage> {
  late String ticker;
  late DateTime asOf;
  late MassiveOverviewFetcher overviewFetcher;
  late Future<StockOverview> _overviewData;
  late MassiveContractAggBarsFetcher barsFetcher;
  late Future<List<AggregateBar>> _barData;

  late MyGraph _myGraph;

  @override
  void initState() {
    super.initState();
    ticker = widget.ticker;
    asOf = widget.asOf;
    overviewFetcher = MassiveOverviewFetcher(ticker: ticker);
    barsFetcher = MassiveContractAggBarsFetcher.thisMonth(ticker);
    _overviewData = overviewFetcher.fetchOverview();
    _barData = barsFetcher.fetchAggregateBars();

    _myGraph = MyGraph(bars: []);
  }

  @override
  void dispose() {
    barsFetcher.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // return SafeArea(child: LineChartSample2());
    return Scaffold(
      appBar: AppBar(title: Text("Stocks Page")),
      body: FutureBuilder<StockOverview>(
        future: _overviewData,
        builder: (BuildContext context, AsyncSnapshot<StockOverview> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}\n${snapshot.stackTrace}'),
            );
          } else if (!snapshot.hasData) {
            return Center(child: Text('No Data Available'));
          } else {
            StockOverview overview = snapshot.data!;

            return SingleChildScrollView(
              child: Column(children: [stockChart(), overview.widget()]),
            );
          }
        },
      ),
    );
  }

  Widget stockChart() {
    return FutureBuilder<List<AggregateBar>>(
      future: _barData,
      builder:
          (BuildContext context, AsyncSnapshot<List<AggregateBar>> snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return AspectRatio(aspectRatio: 16.0 / 9.0, child: _myGraph);
            } else if (snapshot.hasError) {
              return AspectRatio(aspectRatio: 16.0 / 9.0, child: _myGraph);
            } else if (!snapshot.hasData) {
              return AspectRatio(aspectRatio: 16.0 / 9.0, child: _myGraph);
            } else {
              if (snapshot.data!.isEmpty) {
                return AspectRatio(aspectRatio: 16.0 / 9.0, child: _myGraph);
              }
              // return Placeholder();
              List<AggregateBar> data = snapshot.data!;
              final double open = data.first.open;
              final double close = data.last.close;
              final change = (close - open) / open * 100;
              _myGraph = MyGraph(bars: data);
              return Column(
                children: [
                  AspectRatio(aspectRatio: 16.0 / 9.0, child: _myGraph),
                  Text("Change: ${formatPercent(change)}"),
                ],
              );
            }
          },
    );
  }
}

List<AggregateBar> sampledBars(List<AggregateBar> bars, {int maxPoints = 500}) {
  if (bars.length <= maxPoints) return bars;

  double step = bars.length / maxPoints;
  List<AggregateBar> result = [];

  for (int i = 0; i < maxPoints; i++) {
    int index = (i * step).floor(); // evenly spaced
    result.add(bars[index]);
  }

  return result;
}

String formatPercent(double value) {
  final sign = value >= 0 ? '+' : '';
  return '$sign${value.toStringAsFixed(2)}%';
}

class MyGraph extends StatefulWidget {
  final List<AggregateBar> bars;

  MyGraph({super.key, required List<AggregateBar> bars})
    : bars = sampledBars(bars, maxPoints: 50);

  @override
  State<MyGraph> createState() => _MyGraphState();
}

class _MyGraphState extends State<MyGraph> {
  double change = 0.0;
  late LineChartData data;

  @override
  void initState() {
    super.initState();

    if (widget.bars.isNotEmpty) {
      data = makeSub(widget.bars);
      // Delay until after the first frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          data = makeMain(widget.bars);
        });
      });
    } else {
      data = getEmpty();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LineChart(
      data,
      // duration: const Duration(milliseconds: 1000),
      // curve: Curves.easeInOut,
    );
  }

  LineChartData getEmpty() {
    double min = -1.0;
    double max = 1.0;
    List<FlSpot> bars = [FlSpot(0.0, 0.0), FlSpot(1.0, 0.0)];
    return makeBar(bars, min, max);
  }

  LineChartData makeMain(List<AggregateBar> bars) {
    List<FlSpot> bars1 = [];
    double min;
    double max;
    if (bars.isNotEmpty) {
      min = bars.first.close;
      max = bars.first.close;
      for (int i = 0; i < bars.length; i += 1) {
        bars1.add(FlSpot(i.toDouble(), bars[i].close));
        if (min > bars[i].close) {
          min = bars[i].close;
        }
        if (max < bars[i].close) {
          max = bars[i].close;
        }
      }
    } else {
      return getEmpty();
    }
    return makeBar(bars1, min, max);
  }

  LineChartData makeSub(List<AggregateBar> bars) {
    List<FlSpot> bars1 = [];
    double min;
    double max;
    if (bars.isNotEmpty) {
      min = bars.first.close;
      max = bars.first.close;
      for (int i = 0; i < bars.length; i += 1) {
        if (min > bars[i].close) {
          min = bars[i].close;
        }
        if (max < bars[i].close) {
          max = bars[i].close;
        }
      }
      for (int i = 0; i < bars.length; i += 1) {
        bars1.add(FlSpot(i.toDouble(), (min + max) / 2.0));
      }
    } else {
      return getEmpty();
    }
    return makeBar(bars1, min, max);
  }

  LineChartData makeBar(List<FlSpot> spots, double min, double max) {
    const Color lineColor = AppColors.mainGridLineColor;
    return LineChartData(
      minY: min - min * 0.05,
      maxY: max + max * 0.05,
      gridData: FlGridData(
        show: true,
        getDrawingHorizontalLine: (value) {
          return const FlLine(color: lineColor, strokeWidth: 1);
        },
        getDrawingVerticalLine: (value) {
          return const FlLine(color: lineColor, strokeWidth: 1);
        },
      ),
      borderData: FlBorderData(
        show: true,
        border: Border.all(color: lineColor),
      ),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        // bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            // interval: 1,
            getTitlesWidget: bottomTitleWidgets,
            // reservedSize: 30,
          ),
        ),
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        // rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      clipData: FlClipData.all(), // clip overflowing lines
      lineBarsData: [getBarData(spots)],
    );
  }

  LineChartBarData getBarData(List<FlSpot> spots) {
    List<Color> gradientColors = [
      AppColors.contentColorCyan,
      AppColors.contentColorBlue,
    ];
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      // preventCurveOverShooting: true,
      gradient: LinearGradient(colors: gradientColors),
      barWidth: 5,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          colors: gradientColors
              .map((color) => color.withValues(alpha: 0.3))
              .toList(),
        ),
      ),
    );
  }

  Widget bottomTitleWidgets(double value, TitleMeta meta) {
    const style = TextStyle(fontSize: 12, fontWeight: FontWeight.bold);
    if (widget.bars.isEmpty) {
      return Container();
    }
    if (value.toInt() == 0) {
      AggregateBar bar = widget.bars[0];
      DateTime dateTime = bar.dateTime();
      String text = DateFormat("MMM d").format(dateTime);

      return SideTitleWidget(
        meta: meta,
        fitInside: SideTitleFitInsideData(
          enabled: true,
          axisPosition: 0.0,
          parentAxisSize: 1.0,
          distanceFromEdge: 8.0,
        ),
        child: Text(text, style: style),
      );
    }

    if (value.toInt() == widget.bars.length - 1) {
      AggregateBar bar = widget.bars[widget.bars.length - 1];
      DateTime dateTime = bar.dateTime();
      String text = DateFormat("MMM d").format(dateTime);

      return SideTitleWidget(
        meta: meta,
        fitInside: SideTitleFitInsideData(
          enabled: true,
          axisPosition: 0.0,
          parentAxisSize: 0.0,
          distanceFromEdge: 8.0,
        ),
        child: Text(text, style: style),
      );
    }

    return Container(); // don't show other labels
  }
}
