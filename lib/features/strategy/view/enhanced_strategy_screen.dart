import 'package:ballchart/features/management/viewmodel/academy_provider.dart';
import 'package:ballchart/core/utils/text_format.dart';
import 'package:ballchart/core/widgets/app_ui.dart';
import 'package:flutter/material.dart';
import 'package:ballchart/core/constants/colors.dart';
import 'package:ballchart/core/utils/app_messenger.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../../core/constants/basketball_strategy.dart';
import '../../../core/models/strategy_model.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/video_thumbnail.dart';
import '../../../core/widgets/dialogues/CreateStrategyDialog.dart';
import '../../../core/widgets/dialogues/strategy_creation_options_sheet.dart';
import '../../../core/widgets/permission_wrapper.dart';
import 'package:ballchart/features/strategy/widgets/strategy_kpis_sheet.dart';

import '../../player_development/view/coach_training_assignment_screen.dart';
import '../../profile/viewmodel/profile_viewmodel.dart';
import '../../tactics/view/tactical_lab_screen.dart';
import '../viewmodel/strategy_viewmodel.dart';
import 'strategy_detail_screen.dart';

class EnhancedStrategyScreen extends StatefulWidget {
  const EnhancedStrategyScreen({super.key});

  @override
  State<EnhancedStrategyScreen> createState() => _EnhancedStrategyScreenState();
}

class _EnhancedStrategyScreenState extends State<EnhancedStrategyScreen> {
  String _currentView = 'grid'; // grid, list, detail
  String _selectedCategory = 'all';
  String _selectedSort = 'recent';
  final TextEditingController _searchController = TextEditingController();
  StrategyViewmodel? _strategyViewmodel;

  static Color get primaryColor => AppColors.primary;
  static Color get bgColor => AppColors.bg;
  static Color get surfaceHigh => AppColors.surface;
  static Color get outlineColor => AppColors.textMuted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDataWithRetry();
    });
  }

  Future<void> _loadDataWithRetry({int retryCount = 3}) async {
    for (int i = 0; i < retryCount; i++) {
      try {
        final vm = context.read<StrategyViewmodel>();
        _strategyViewmodel = vm;
        
        // Load all data in parallel
        await Future.wait([
          vm.loadStrategies(),
          vm.loadCategoriesAndTags(),
        ]);
        
        vm.startLiveSync();
        
        final profileVm = context.read<ProfileViewmodel>();
        if (profileVm.user == null) {
          await profileVm.loadProfile(forceRefresh: true);
        }
        break;
      } catch (e) {
        if (i == retryCount - 1) {
          if (mounted) {
            AppMessenger.showSnackBar(context, 
              SnackBar(
                content: Text('Failed to load strategies: ${e.toString().replaceAll('Exception: ', '')}'),
                backgroundColor: AppColors.danger,
                duration: const Duration(seconds: 5),
                action: SnackBarAction(
                  label: 'Retry',
                  textColor: AppColors.textPrimary,
                  onPressed: () => _loadDataWithRetry(),
                ),
              ),
            );
          }
        } else {
          await Future.delayed(Duration(milliseconds: 1000 * (i + 1)));
        }
      }
    }
  }

  @override
  void dispose() {
    _strategyViewmodel?.stopLiveSync();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // When the keyboard shrinks height (~300px), fixed header/search
            // would overflow — keep chrome scrollable and content flexible.
            final chromeMaxHeight = (constraints.maxHeight * 0.55).clamp(120.0, constraints.maxHeight);
            return Column(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: chromeMaxHeight),
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildHeader(),
                        _buildSearchAndFilters(),
                        _buildViewToggle(),
                      ],
                    ),
                  ),
                ),
                Expanded(child: _buildContent()),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Consumer<ProfileViewmodel>(
      builder: (context, profileVm, _) {
        final role = (profileVm.user?.role ?? '').toLowerCase();
        final isStaff = const {'admin', 'head_coach', 'coach', 'assistant_coach', 'custom'}.contains(role);

        return Padding(
          padding: const EdgeInsets.fromLTRB(kPagePadding, 12, 10, 14),
          child: PageTitle(
            'Playbook',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isStaff) ...[
                  _headerAction(
                    Icons.track_changes_rounded,
                    'Playbook targets',
                    () => showStrategyKpisSheet(context),
                  ),
                  _headerAction(
                    Icons.assignment_turned_in_outlined,
                    'Assign training',
                    () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const CoachTrainingAssignmentScreen()),
                    ),
                  ),
                ],
                _headerAction(
                  Icons.draw_outlined,
                  'Tactical lab',
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const TacticalLabScreen()),
                  ),
                ),
                PermissionWrapper(
                  permission: 'createStrategy',
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4, right: 10),
                    child: IconButton.filled(
                      tooltip: 'Create strategy',
                      onPressed: () => _showCreateStrategyDialog(context),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                      ),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _headerAction(IconData icon, String tooltip, VoidCallback onPressed) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      onPressed: onPressed,
      icon: Icon(icon, color: AppColors.textSecondary, size: 24),
    );
  }

  Widget _buildSearchAndFilters() {
    return Consumer<StrategyViewmodel>(
      builder: (context, vm, _) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              // Search bar
              TextField(
                controller: _searchController,
                onChanged: vm.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search plays',
                  prefixIcon: Icon(Icons.search_rounded, color: AppColors.textMuted),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          icon: Icon(Icons.close_rounded, color: AppColors.textMuted, size: 20),
                          onPressed: () {
                            _searchController.clear();
                            vm.setSearchQuery('');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              // Category and sort filters
              Row(
                children: [
                  Expanded(
                    child: _buildFilterDropdown(
                      'Category',
                      [
                        {'value': 'all', 'label': 'All categories'},
                        ...vm.categories.map(
                          (c) => {'value': c, 'label': BasketballStrategy.categoryLabel(c)},
                        ),
                      ],
                      _selectedCategory,
                      (value) {
                        _selectedCategory = value;
                        vm.setCategory(value == 'all' ? '' : value);
                      },
                      isMap: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildFilterDropdown(
                      'Sort by',
                      [
                        {'value': 'recent', 'label': 'Newest'},
                        {'value': 'popular', 'label': 'Popular'},
                        {'value': 'views', 'label': 'Most viewed'},
                        {'value': 'likes', 'label': 'Most liked'},
                      ],
                      _selectedSort,
                      (value) {
                        _selectedSort = value;
                        vm.setSortOrder(value);
                      },
                      isMap: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterDropdown(
    String label,
    dynamic items,
    String selectedValue,
    Function(String) onChanged, {
    bool isMap = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: surfaceHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: outlineColor.withOpacity(0.2)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedValue,
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down, color: outlineColor.withOpacity(0.7)),
          items: items.map<DropdownMenuItem<String>>((item) {
            final value = isMap ? item['value'] : item;
            final displayText = isMap ? item['label'] : item;
            return DropdownMenuItem<String>(
              value: value,
              child: Text(displayText, style: TextStyle(color: AppColors.textPrimary)),
            );
          }).toList(),
          onChanged: (String? value) {
  if (value != null) onChanged(value);
},
          dropdownColor: AppColors.surface,
          style: TextStyle(color: AppColors.textPrimary),
        ),
      ),
    );
  }

  Widget _buildViewToggle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 14),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            _buildViewToggleItem('Grid', 'grid'),
            _buildViewToggleItem('List', 'list'),
            _buildViewToggleItem('Stats', 'analytics'),
          ],
        ),
      ),
    );
  }

  Widget _buildViewToggleItem(String label, String value) {
    final selected = _currentView == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _currentView = value),
          child: Container(
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.surfaceRaised : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: selected ? AppColors.borderStrong : Colors.transparent),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.textPrimary : AppColors.textMuted,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_currentView == 'analytics') {
      return _buildAnalyticsView();
    }
    
    return Consumer<StrategyViewmodel>(
      builder: (context, vm, _) {
        if (vm.isLoading && vm.allStrategies.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: primaryColor),
                SizedBox(height: 16),
                Text('Loading Strategies...', style: TextStyle(color: AppColors.textSecondary)),
              ],
            ),
          );
        }

        if (vm.errorMessage != null && vm.allStrategies.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, color: AppColors.danger, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    'Error Loading Strategies',
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    vm.errorMessage!,
                    style: TextStyle(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => _loadDataWithRetry(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: AppColors.onPrimary,
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        if (vm.allStrategies.isEmpty) return _buildEmptyState();
        if (vm.strategies.isEmpty) {
          return Center(
            child: Text(
              'No plays match your search.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 15),
            ),
          );
        }

        if (_currentView == 'grid') {
          return _buildGridView(vm.strategies);
        } else {
          return _buildListView(vm.strategies);
        }
      },
    );
  }

  Widget _buildGridView(List<StrategyModel> strategies) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 0, kPagePadding, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 208,
      ),
      itemCount: strategies.length,
      itemBuilder: (context, index) => _strategyCard(strategies[index]),
    );
  }

  Widget _buildListView(List<StrategyModel> strategies) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 0, kPagePadding, 24),
      itemCount: strategies.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _strategyListItem(strategies[index]),
    );
  }

  Widget _buildAnalyticsView() {
    final userId = context.watch<ProfileViewmodel>().user?.id ?? '';
    return Consumer<StrategyViewmodel>(
      builder: (context, vm, _) {
        final recent = vm.recentStrategies.take(5).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(kPagePadding, 0, kPagePadding, 24),
          children: [
            StatStrip([
              ('${vm.allStrategies.length}', 'Plays'),
              ('${vm.strategiesBy(userId).length}', 'By you'),
              ('${vm.popularStrategies.length}', 'Liked'),
            ]),
            const SizedBox(height: 20),
            const SectionHeader('Recently added'),
            const SizedBox(height: 4),
            if (recent.isEmpty)
              Text('No plays yet.', style: TextStyle(color: AppColors.textMuted, fontSize: 14)),
            for (final strategy in recent) ...[
              _strategyListItem(strategy),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }

  Widget _thumbnail(StrategyModel strategy) {
    final thumb = resolveStrategyThumbnailDisplay(strategy).trim();
    final hasVideo = strategy.videoUrl.trim().isNotEmpty;
    final fallback = ColoredBox(
      color: AppColors.surfaceAlt,
      child: Center(
        child: Icon(
          hasVideo ? Icons.play_circle_outline_rounded : Icons.sports_basketball_outlined,
          color: AppColors.textHint,
          size: 32,
        ),
      ),
    );
    if (thumb.isEmpty) return fallback;
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.network(thumb, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback),
        if (hasVideo)
          const Center(
            child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 36),
          ),
      ],
    );
  }

  Widget _counts(StrategyModel strategy) {
    final style = TextStyle(color: AppColors.textMuted, fontSize: 12);
    return Row(
      children: [
        Icon(Icons.visibility_outlined, color: AppColors.textMuted, size: 15),
        const SizedBox(width: 4),
        Text('${strategy.viewCount}', style: style),
        const Spacer(),
        _buildLikeButton(strategy),
      ],
    );
  }

  Widget _strategyCard(StrategyModel strategy) {
    return GestureDetector(
      onLongPress: () => _showStrategyOptions(strategy),
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: () => _showStrategyDetails(strategy),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 96, width: double.infinity, child: _thumbnail(strategy)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strategy.title,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      BasketballStrategy.categoryLabel(strategy.category),
                      style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    _counts(strategy),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _strategyListItem(StrategyModel strategy) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      onTap: () => _showStrategyDetails(strategy),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(width: 76, height: 60, child: _thumbnail(strategy)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strategy.title,
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${BasketballStrategy.categoryLabel(strategy.category)}, ${strategy.createdByName.displayCase}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
                Text(
                  _formatDate(strategy.createdAt),
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),
          _buildLikeButton(strategy),
          IconButton(
            tooltip: 'More',
            icon: Icon(Icons.more_vert_rounded, color: AppColors.textMuted, size: 20),
            onPressed: () => _showStrategyOptions(strategy),
          ),
        ],
      ),
    );
  }

  Widget _buildLikeButton(StrategyModel strategy) {
    final userId = context.read<ProfileViewmodel>().user?.id ?? '';
    final isLiked = strategy.likedBy.contains(userId);
    return Semantics(
      button: true,
      label: isLiked ? 'Remove like' : 'Like',
      child: InkResponse(
        radius: 24,
        onTap: () => _toggleLike(strategy, isLiked),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: isLiked ? AppColors.danger : AppColors.textMuted,
                size: 18,
              ),
              const SizedBox(width: 4),
              Text(
                '${strategy.likeCount}',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleLike(StrategyModel strategy, bool isLiked) async {
    final vm = context.read<StrategyViewmodel>();
    await (isLiked ? vm.unlikeStrategy(strategy.id) : vm.likeStrategy(strategy.id));
    if (mounted && vm.errorMessage != null) {
      AppMessenger.show(
        context,
        message: 'Could not save your like. Please try again.',
        kind: AppMessageKind.error,
      );
    }
  }

  Widget _buildEmptyState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(kPagePadding, 8, kPagePadding, 24),
      child: Column(
        children: [
          const EmptyCard(
            icon: Icons.menu_book_rounded,
            title: 'Your playbook is empty',
            message: 'Plays created by your academy staff appear here.',
          ),
          const SizedBox(height: 16),
          PermissionWrapper(
            permission: 'createStrategy',
            child: ElevatedButton(
              onPressed: () => _showCreateStrategyDialog(context),
              child: const Text('Create strategy'),
            ),
          ),
        ],
      ),
    );
  }

  void _showStrategyDetails(StrategyModel strategy) {
    // Increment view count
    context.read<StrategyViewmodel>().incrementViewCount(strategy.id);
    
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StrategyDetailScreen(strategy: strategy),
      ),
    );
  }

  Future<void> _showStrategyOptions(StrategyModel strategy) async {
    final canManage = context.read<AcademyProvider>().hasPermission('createStrategy');
    final action = await showModalBottomSheet<_StrategyAction>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _StrategyOptionsSheet(title: strategy.title, canManage: canManage),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _StrategyAction.share:
        await shareStrategyAsPdf(context, strategy);
      case _StrategyAction.edit:
        await _editStrategy(strategy);
      case _StrategyAction.delete:
        await _deleteStrategy(strategy);
    }
  }

  Future<void> _editStrategy(StrategyModel strategy) async {
    final vm = context.read<StrategyViewmodel>();
    final edit = await showDialog<_StrategyEdit>(
      context: context,
      builder: (_) => _EditStrategyDialog(strategy: strategy),
    );
    if (edit == null) return;
    await _runAndReport(
      () => vm.updateStrategy(
        strategy.id,
        title: edit.title,
        category: edit.category,
        sourceText: edit.description,
      ),
      success: 'Strategy updated',
      failure: 'Could not update the strategy',
    );
  }

  Future<void> _deleteStrategy(StrategyModel strategy) async {
    final vm = context.read<StrategyViewmodel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete strategy?'),
        content: Text('"${strategy.title}" will be removed for everyone in your academy.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('Delete', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _runAndReport(
      () => vm.deleteStrategy(strategy.id),
      success: 'Strategy deleted',
      failure: 'Could not delete the strategy',
    );
  }

  Future<void> _runAndReport(
    Future<void> Function() action, {
    required String success,
    required String failure,
  }) async {
    var ok = true;
    try {
      await action();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    AppMessenger.show(
      context,
      message: ok ? success : '$failure. Please try again.',
      kind: ok ? AppMessageKind.success : AppMessageKind.error,
    );
  }

  Future<void> _showCreateStrategyDialog(BuildContext context) async {
    final vm = context.read<StrategyViewmodel>();
    final entry = await showStrategyCreationOptionsSheet(context);
    if (!context.mounted || entry == null) return;

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => CreateStrategyDialog(
        entry: entry,
        onStrategyCreated:
            (title, description, category, sourceTypeForApi, plays, imagePath, videoUrl, tags, referenceUrl) async {
          await vm.createStrategy(
                title: title,
                category: category,
                sourceType: sourceTypeForApi,
                sourceText: description,
                videoUrl: (videoUrl ?? '').trim().isEmpty ? null : videoUrl!.trim(),
                tags: tags,
                metadata: {
                  'playSteps': plays,
                  'revisionState': 'draft',
                  'creationEntry': entry.name,
                  if (referenceUrl != null && referenceUrl.trim().isNotEmpty) 'referenceUrl': referenceUrl.trim(),
                  if (imagePath != null && imagePath.isNotEmpty) 'localDiagramPath': imagePath,
                },
              );
        },
      ),
    );

    if (created == true && mounted) {
      AppMessenger.show(
        context,
        message: 'Strategy created successfully!',
        kind: AppMessageKind.success,
      );
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

enum _StrategyAction { edit, share, delete }

class _StrategyOptionsSheet extends StatelessWidget {
  const _StrategyOptionsSheet({required this.title, required this.canManage});

  final String title;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, String label, _StrategyAction action, {bool destructive = false}) {
      return SettingsRow(
        icon: icon,
        title: label,
        destructive: destructive,
        onTap: () => Navigator.pop(context, action),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            if (canManage) row(Icons.edit_outlined, 'Edit', _StrategyAction.edit),
            row(Icons.ios_share_rounded, 'Share as PDF', _StrategyAction.share),
            if (canManage)
              row(Icons.delete_outline_rounded, 'Delete', _StrategyAction.delete, destructive: true),
          ],
        ),
      ),
    );
  }
}

class _StrategyEdit {
  const _StrategyEdit(this.title, this.category, this.description);

  final String title;
  final String category;
  final String description;
}

class _EditStrategyDialog extends StatefulWidget {
  const _EditStrategyDialog({required this.strategy});

  final StrategyModel strategy;

  @override
  State<_EditStrategyDialog> createState() => _EditStrategyDialogState();
}

class _EditStrategyDialogState extends State<_EditStrategyDialog> {
  late final _title = TextEditingController(text: widget.strategy.title);
  late final _description = TextEditingController(text: widget.strategy.sourceText);
  late String _category = BasketballStrategy.normalizeCategory(widget.strategy.category);
  String? _titleError;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Enter a title');
      return;
    }
    Navigator.pop(context, _StrategyEdit(title, _category, _description.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit strategy'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 6),
            TextField(
              controller: _title,
              decoration: InputDecoration(labelText: 'Title', errorText: _titleError),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in BasketballStrategy.categories)
                  DropdownMenuItem(value: c, child: Text(BasketballStrategy.categoryLabel(c))),
              ],
              onChanged: (value) => setState(() => _category = value ?? _category),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
