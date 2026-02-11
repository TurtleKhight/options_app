import 'dart:async';
import 'dart:collection';

import 'package:http/http.dart';

typedef FetchTask<T> = Future<T> Function(CancelToken);

class FetchRequest<T> {
  final CancelToken cancelToken;
  final Future<T> future;
  FetchRequest({required this.cancelToken, required this.future});
  void cancel() {
    cancelToken.cancel();
  }
}

class _QueuedTask<T> {
  final FetchTask<T> task;
  final Completer<T> completer;
  final CancelToken cancelToken;
  _QueuedTask({
    required this.task,
    required this.completer,
    required this.cancelToken,
  });
}

class CancelToken {
  bool _cancelled = false;
  bool isCancelled() {return _cancelled;}
  void cancel() {_cancelled = true;}
}

class Fetcher {
  // needed so that there is only one instance in the app
  Fetcher._internal();
  static final Fetcher instance = Fetcher._internal();

  // queue of tasks that need to be done
  final Queue<_QueuedTask> _queue = Queue();
  // tasks that are currently being done
  final Map<int, _QueuedTask> _runningTasks = {};

  // queue of used tokens that will expire
  Queue<DateTime> _tokens = Queue();
  final int maxTokens = 5;
  final Duration tokenTTL = Duration(seconds: 60);

  bool _running = false; // running if currently emptying the task queue

  FetchRequest<T> newFetch<T>(FetchTask<T> task, {bool priority = false, CancelToken? cancelToken}) {
    cancelToken ??= CancelToken();
    final completer = Completer<T>();
    _QueuedTask<T> newQueuedTask = _QueuedTask<T>(
      task: task,
      completer: completer,
      cancelToken: cancelToken,
    );
    if (priority) {
      print("Task ADDED (FRONT)");
      _queue.addFirst(newQueuedTask);
    } else {
      print("Task ADDED (BACK)");
      _queue.addLast(newQueuedTask);
    }

    _run(); // start the queue processor if not running
    return FetchRequest(cancelToken: cancelToken, future: completer.future);
  }

  FetchRequest<Response> newMassiveFetch(String url, {bool priority = false, CancelToken? cancelToken, bool consumeToken = true}) {
  return Fetcher.instance.newFetch((CancelToken token) async {
      if (token.isCancelled()) {
        throw Exception('Fetch cancelled');
      }
      // TODO: handle parse error
      final Uri uri = Uri.parse(url);
      if (consumeToken) {
        _tokens.addLast(DateTime.now()); // consume token
      }
      Response response;
      while (true) {
        if (token.isCancelled()) {
          throw Exception('Fetch cancelled');
        }
        response = await get(uri);
        if (response.statusCode == 200) {
          break;
        } if (response.statusCode == 429) {
          await Fetcher.instance.got429();
        } else {
         throw Exception('Status Code ${response.statusCode}');
        }
      }

      if (token.isCancelled()) {
        throw Exception('Fetch cancelled');
      }
      return response;
    }, priority: priority, cancelToken: cancelToken);
  }

  void _pruneTokens() {
    final now = DateTime.now();
    while (_tokens.isNotEmpty && now.difference(_tokens.first) >= tokenTTL) {
      _tokens.removeFirst();
    }
  }

  Future<void> _waitForToken() async {
    while (true) {
      _pruneTokens();
      if (_tokens.length < maxTokens) return;

      final oldest = _tokens.first;
      final waitTime = tokenTTL - DateTime.now().difference(oldest);
      await Future.delayed(waitTime);
    }
  }

  void _run() async {
    if (_running) return;
    _running = true;

    while (_queue.isNotEmpty) {
      await _waitForToken();
      final current = _queue.removeFirst();
      if (current.cancelToken.isCancelled()) {
        print("Task CANCELLED (SKIPPED)");
        continue;
      }
      print("Task STARTED");
      try {
        final result = await current.task(current.cancelToken);
        if (!current.completer.isCompleted) {
          current.completer.complete(result);
        }
      } catch (e, st) {
        if (!current.completer.isCompleted) {
          current.completer.completeError(e, st);
        }
      } finally {
        print("Task FINISHED");
      }
    }

    _running = false;
  }

  Future<void> got429() async {
    Fetcher.instance.printDetails();
    _pruneTokens();
    // ensure bucket is full
    final now = DateTime.now();
    while (_tokens.length < maxTokens) {
      _tokens.addLast(now);
    }
    final oldest = _tokens.first;
    final waitTime = tokenTTL - DateTime.now().difference(oldest);
    // push all existing tokens 1s into the future
    final updated = Queue<DateTime>();
    for (final token in _tokens) {
      updated.addLast(token.add(const Duration(seconds: 1)));
    }
    _tokens = updated;
    Fetcher.instance.printDetails();
    print("But we're waiting for ${waitTime.inSeconds}");
    await Future.delayed(waitTime);
  }

  void printDetails(){
    print("Queue: ${_queue.length}, token: ${_tokens.length}, running: ${_runningTasks.length}");
    print("------------------------------");
    for (final task in _queue) {
      final status = task.cancelToken.isCancelled() ? "X" : "O";
      print("$status task in queue");
    }
    print("------------------------------");
    for (final token in _tokens) {
      final waitTime = tokenTTL - DateTime.now().difference(token);
      print("token expires: ${waitTime.inSeconds}");
    }
    print("------------------------------");
    for (final task in _runningTasks.values) {
      final status = task.cancelToken.isCancelled() ? "X" : "O";
      print("$status task running");
    }
  }
}