import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/basketball_strategy.dart';
import '../../../core/models/strategy_model.dart';
import '../../../core/repositories/strategy_repository.dart';

class StrategyViewmodel extends ChangeNotifier {
  final StrategyRepository _repository = StrategyRepository();

  List<StrategyModel> _strategies = [];

  /// Strategies after the current category, tag, search and sort. The API
  /// returns the whole academy feed, so narrowing happens here.
  List<StrategyModel> get strategies {
    final query = _searchQuery.trim().toLowerCase();
    final list = _strategies.where((s) {
      if (_selectedCategory.isNotEmpty &&
          BasketballStrategy.categoryLabel(s.category) !=
              BasketballStrategy.categoryLabel(_selectedCategory)) {
        return false;
      }
      if (_selectedTag.isNotEmpty && !s.tags.contains(_selectedTag)) return false;
      if (query.isEmpty) return true;
      return s.title.toLowerCase().contains(query) ||
          s.sourceText.toLowerCase().contains(query) ||
          s.createdByName.toLowerCase().contains(query) ||
          s.tags.any((t) => t.toLowerCase().contains(query));
    }).toList();
    list.sort((a, b) {
      final byMetric = switch (_sortBy) {
        'views' => b.viewCount.compareTo(a.viewCount),
        'likes' || 'likeCount' => b.likeCount.compareTo(a.likeCount),
        'popular' => (b.likeCount * 3 + b.viewCount).compareTo(a.likeCount * 3 + a.viewCount),
        _ => 0,
      };
      return byMetric != 0 ? byMetric : b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  /// Every loaded strategy, ignoring filters.
  List<StrategyModel> get allStrategies => _strategies;

  List<String> _categories = [];
  List<String> get categories => _categories;

  List<String> _tags = [];
  List<String> get tags => _tags;

  List<StrategyModel> strategiesBy(String userId) =>
      _strategies.where((s) => userId.isNotEmpty && s.createdById == userId).toList();

  /// Strategies at least one person has liked.
  List<StrategyModel> get popularStrategies =>
      _strategies.where((s) => s.likeCount > 0).toList();

  List<StrategyModel> get recentStrategies =>
      [..._strategies]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String _currentFilter = 'all';
  String get currentFilter => _currentFilter;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  String _selectedCategory = '';
  String get selectedCategory => _selectedCategory;

  String _selectedTag = '';
  String get selectedTag => _selectedTag;

  String _sortBy = 'createdAt';
  String get sortBy => _sortBy;

  Timer? _liveTimer;

  // Load strategies with optional filters
  Future<void> loadStrategies({bool silent = false}) async {
    if (!silent) {
      _setLoading(true);
    }
    try {
      _strategies = await _repository.getStrategies();
      _errorMessage = null;
      if (!silent) {
        _setLoading(false);
      } else {
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      if (!silent) {
        _setLoading(false);
      } else {
        notifyListeners();
      }
    }
  }

  // Load categories and tags
  Future<void> loadCategoriesAndTags() async {
    try {
      final futures = await Future.wait([
        _repository.getCategories(),
        _repository.getTags(),
      ]);
      _categories = {...BasketballStrategy.categories, ...futures[0]}.toList();
      _tags = {...BasketballStrategy.suggestedTags, ...futures[1]}.toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  // Create strategy with enhanced options
  Future<void> createStrategy({
    required String title,
    required String category,
    required String sourceType,
    required String sourceText,
    String? videoUrl,
    String? thumbnailUrl,
    List<String>? tags,
    bool isPublic = true,
    Map<String, dynamic>? metadata,
  }) async {
    _setLoading(true);
    try {
      final created = await _repository.createStrategy(
        title: title,
        category: category,
        sourceType: sourceType,
        sourceText: sourceText,
        videoUrl: videoUrl ?? '',
        thumbnailUrl: thumbnailUrl,
        tags: tags,
        isPublic: isPublic,
        metadata: metadata,
      );
      _strategies = [created, ..._strategies];
      // Re-fetch once to avoid partial local state after creation.
      final latest = await _repository.getStrategies(
        category: _selectedCategory,
        tag: _selectedTag,
        search: _searchQuery,
        sortBy: _sortBy,
      );
      _strategies = latest;
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _setLoading(false);
      rethrow;
    }
  }

  // Update strategy
  Future<void> updateStrategy(String id, {
    String? title,
    String? category,
    String? sourceText,
    String? videoUrl,
    String? thumbnailUrl,
    List<String>? tags,
    bool? isPublic,
    Map<String, dynamic>? metadata,
  }) async {
    _setLoading(true);
    try {
      final updated = await _repository.updateStrategy(id,
        title: title,
        category: category,
        sourceText: sourceText,
        videoUrl: videoUrl,
        thumbnailUrl: thumbnailUrl,
        tags: tags,
        isPublic: isPublic,
        metadata: metadata,
      );
      
      // Update in local list
      final index = _strategies.indexWhere((s) => s.id == id);
      if (index != -1) {
        _strategies[index] = updated;
      }
      
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _setLoading(false);
      rethrow;
    }
  }

  // Delete strategy
  Future<void> deleteStrategy(String id) async {
    _setLoading(true);
    try {
      await _repository.deleteStrategy(id);
      _strategies.removeWhere((s) => s.id == id);
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _setLoading(false);
      rethrow;
    }
  }

  // Like strategy
  Future<void> likeStrategy(String id) async {
    _errorMessage = null;
    try {
      final updated = await _repository.likeStrategy(id);
      final index = _strategies.indexWhere((s) => s.id == id);
      if (index != -1) {
        _strategies[index] = updated;
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  // Unlike strategy
  Future<void> unlikeStrategy(String id) async {
    _errorMessage = null;
    try {
      final updated = await _repository.unlikeStrategy(id);
      final index = _strategies.indexWhere((s) => s.id == id);
      if (index != -1) {
        _strategies[index] = updated;
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      notifyListeners();
    }
  }

  // Increment view count
  Future<void> incrementViewCount(String id) async {
    try {
      final updated = await _repository.incrementViewCount(id);
      final index = _strategies.indexWhere((s) => s.id == id);
      if (index != -1) {
        _strategies[index] = updated;
      }
      notifyListeners();
    } catch (e) {
      // Silently fail for view count
    }
  }

  // Set filters
  void setFilter(String filter) {
    _currentFilter = filter;
    switch (filter) {
      case 'all':
        _selectedCategory = '';
        _selectedTag = '';
        break;
      case 'popular':
        _sortBy = 'likeCount';
        break;
      case 'recent':
        _sortBy = 'createdAt';
        break;
      case 'mine':
        _selectedCategory = '';
        _selectedTag = '';
        break;
    }
    loadStrategies();
  }

  // Set search query
  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // Set category filter
  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  // Set tag filter
  void setTag(String tag) {
    _selectedTag = tag;
    notifyListeners();
  }

  // Set sort order
  void setSortOrder(String sortBy) {
    _sortBy = sortBy;
    notifyListeners();
  }

  // Clear all filters
  void clearFilters() {
    _currentFilter = 'all';
    _searchQuery = '';
    _selectedCategory = '';
    _selectedTag = '';
    _sortBy = 'createdAt';
    loadStrategies();
  }

  // Start live sync
  void startLiveSync() {
    _liveTimer?.cancel();
    _liveTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      loadStrategies(silent: true);
    });
  }

  // Stop live sync
  void stopLiveSync() {
    _liveTimer?.cancel();
    _liveTimer = null;
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    stopLiveSync();
    super.dispose();
  }
}
