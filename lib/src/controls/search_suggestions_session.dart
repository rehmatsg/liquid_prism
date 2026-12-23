import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:liquid_prism/src/controls/prism_search_controller.dart';
import 'package:liquid_prism/src/controls/prism_search_suggestions.dart';

/// The type-ahead lifecycle behind [PrismSearchSuggestions.load].
///
/// It re-reads the configuration on every use, since apps rebuild it inline.
@internal
class SearchSuggestionsSession<T extends Object> extends ChangeNotifier {
  new(this._config);

  static const Duration slowAfter = Duration(milliseconds: 250);

  final PrismSearchSuggestions<T> Function() _config;

  Timer? _debounce;
  Timer? _slow;
  int _generation = 0;
  bool _disposed = false;
  PrismSearchSuggestionsRequest? _wanted;
  Object? _next;

  List<T> _items = const [];
  bool _loading = false;
  bool _loadingMore = false;
  bool _isSlow = false;
  Object? _error;
  Object? _moreError;

  List<T> get items => _items;
  bool get isLoading => _loading;

  /// Whether a first load has run long enough to show placeholders.
  bool get isSlow => _isSlow;
  bool get isLoadingMore => _loadingMore;
  bool get hasMore => _next != null;
  Object? get error => _error;
  Object? get moreError => _moreError;

  /// Loads for [query] unless that is what is shown or on its way.
  void search(
    String query, {
    List<PrismSearchToken<Object>> tokens = const [],
    bool immediately = false,
  }) {
    final request = PrismSearchSuggestionsRequest(
      query: query.trim(),
      tokens: tokens,
    );
    if (_disposed) return;
    if (request == _wanted) {
      if (immediately && (_debounce?.isActive ?? false)) {
        _debounce!.cancel();
        unawaited(_first(request));
      }
      return;
    }
    _wanted = request;
    if (immediately) {
      _restart(request);
    } else {
      _begin();
      _debounce = Timer(_config().debounce, () => unawaited(_first(request)));
    }
  }

  /// Loads the same request again and keeps the items until it answers.
  void refresh() {
    final request = _wanted;
    if (request == null || _disposed) return;
    _restart(request);
  }

  void retry() {
    final request = _wanted;
    if (request == null || _disposed) return;
    if (_error == null) {
      if (_moreError == null) return;
      _moreError = null;
      loadMore();
      return;
    }
    _restart(request);
  }

  void _restart(PrismSearchSuggestionsRequest request) {
    _begin();
    unawaited(_first(request));
  }

  void _begin() {
    _abandon();
    _loading = true;
    notifyListeners();
  }

  /// Ignores what is on its way and any page or error the items came with.
  void _abandon() {
    _debounce?.cancel();
    _generation++;
    _next = null;
    _loadingMore = false;
    _error = null;
    _moreError = null;
  }

  /// Drops what is on its way and what was asked for, so that the next search
  /// loads again; the items stay.
  void forget() {
    if (_disposed) return;
    _abandon();
    _wanted = null;
    _settle();
  }

  /// Starts over without items.
  void clear() {
    forget();
    _items = const [];
  }

  void _settle() {
    _slow?.cancel();
    _slow = null;
    _isSlow = false;
    _loading = false;
  }

  Future<void> _first(PrismSearchSuggestionsRequest request) async {
    final generation = _generation;
    final load = _config().load;
    if (_disposed || load == null) return;
    _slow ??= Timer(slowAfter, () {
      _isSlow = true;
      notifyListeners();
    });
    try {
      final page = await load(request);
      if (_disposed || generation != _generation) return;
      _items = page.items;
      _next = page.items.isEmpty ? null : page.next;
    } on Object catch (error) {
      if (_disposed || generation != _generation) return;
      _items = const [];
      _error = error;
    }
    _settle();
    notifyListeners();
  }

  /// Loads the following page once; a failed one waits for [retry].
  void loadMore() => unawaited(_more());

  Future<void> _more() async {
    final request = _wanted;
    final cursor = _next;
    final load = _config().load;
    if (_disposed ||
        load == null ||
        request == null ||
        cursor == null ||
        _loading ||
        _loadingMore ||
        _moreError != null) {
      return;
    }
    final generation = _generation;
    _loadingMore = true;
    notifyListeners();
    try {
      final page = await load(
        PrismSearchSuggestionsRequest(
          query: request.query,
          tokens: request.tokens,
          cursor: cursor,
        ),
      );
      if (_disposed || generation != _generation) return;
      _items = [..._items, ...page.items];
      _next = page.items.isEmpty ? null : page.next;
    } on Object catch (error) {
      if (_disposed || generation != _generation) return;
      _moreError = error;
    }
    _loadingMore = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    _slow?.cancel();
    super.dispose();
  }
}
