import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/shared/widgets/filter_bottom_sheet.dart';
import 'package:money_tracker/shared/widgets/month_filter_selector.dart';
import 'package:money_tracker/themes/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/services/notification_service.dart';
import '../widgets/home_hero_card.dart';
import '../widgets/today_budget_card.dart';
import '../widgets/transaction_list_view.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onVoiceTap;
  final VoidCallback? onScanTap;
  final VoidCallback? onSavingsTap;
  final VoidCallback? onRecurringTap;

  const HomeScreen({
    super.key,
    this.onVoiceTap,
    this.onScanTap,
    this.onSavingsTap,
    this.onRecurringTap,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showKekayaanMode = false;
  final ScrollController _scrollController = ScrollController();
  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey _searchBarKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_onSearchFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService.requestPermissions();
    });
  }

  void _onSearchFocusChange() {
    if (!_searchFocusNode.hasFocus) return;
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted || !_scrollController.hasClients) return;
      final targetCtx = _searchBarKey.currentContext;
      if (targetCtx == null || !targetCtx.mounted) return;
      final renderObject = targetCtx.findRenderObject();
      if (renderObject == null) return;
      const stickyHeaderHeight = 116.0;
      final revealed = RenderAbstractViewport.of(
        renderObject,
      ).getOffsetToReveal(renderObject, 0.0);
      final max = _scrollController.position.maxScrollExtent;
      final target = (revealed.offset - stickyHeaderHeight).clamp(0.0, max);
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_onSearchFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 19) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ExpenseProvider>(
      builder: (context, provider, child) {
        return CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // 1. AppBar kaca transparan dengan sapaan + badge transaksi
            SliverAppBar(
              systemOverlayStyle: SystemUiOverlayStyle.dark,
              backgroundColor: Colors.transparent,
              expandedHeight: 60.0,
              floating: false,
              pinned: true,
              elevation: 0,
              centerTitle: false,
              titleSpacing: 20,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _greeting(),
                    style: const TextStyle(
                      color: AppTheme.deepInk,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    DateFormat(
                      'EEEE, d MMMM yyyy',
                      'id_ID',
                    ).format(DateTime.now()),
                    style: const TextStyle(
                      color: AppTheme.mutedText,
                      fontWeight: FontWeight.w500,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.white),
                      ),
                      child: Text(
                        '${provider.expenses.length} transaksi',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.electricCobalt,
                          fontFeatures: AppTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // 2. Hero Open Glass + Quick Actions
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: HomeHeroCard(
                  showKekayaanMode: _showKekayaanMode,
                  onModeChanged: (value) =>
                      setState(() => _showKekayaanMode = value),
                  onVoiceTap: widget.onVoiceTap,
                  onScanTap: widget.onScanTap,
                  onSavingsTap: widget.onSavingsTap,
                  onRecurringTap: widget.onRecurringTap,
                ),
              ),
            ),

            // 2b. Jatah Hari Ini
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: TodayBudgetCard(),
              ),
            ),

            // 3. Sticky Filter Bar kaca
            SliverPersistentHeader(
              pinned: true,
              delegate: _StickyFilterDelegate(
                minHeight: 60.0,
                maxHeight: 60.0,
                child: Container(
                  color: AppTheme.scaffoldBg.withValues(alpha: 0.92),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.trackNeutral),
                        ),
                        child: IconButton(
                          icon: const FaIcon(
                            FontAwesomeIcons.sliders,
                            size: 16,
                            color: AppTheme.deepInk,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 42,
                            minHeight: 42,
                          ),
                          padding: EdgeInsets.zero,
                          tooltip: 'Filter Lanjutan',
                          onPressed: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) => const FilterBottomSheet(),
                            );
                          },
                        ),
                      ),
                      Expanded(
                        child: MonthFilterSelector(provider: provider),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 4. Search Bar kaca
            SliverToBoxAdapter(
              child: Padding(
                key: _searchBarKey,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  scrollPadding: const EdgeInsets.only(
                    top: 130.0,
                    bottom: 20.0,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Cari transaksi...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppTheme.mutedText,
                    ),
                    suffixIcon: provider.searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            tooltip: 'Batalkan pencarian',
                            onPressed: () {
                              _searchController.clear();
                              provider.setSearchQuery('');
                              _searchFocusNode.unfocus();
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.85),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppTheme.white),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppTheme.white),
                    ),
                  ),
                  style: const TextStyle(fontSize: 14, color: AppTheme.deepInk),
                  onChanged: (v) => provider.setSearchQuery(v),
                ),
              ),
            ),

            // 5. List Transaksi
            TransactionListView(expenses: provider.expenses),

            // 6. Spacer keyboard
            SliverToBoxAdapter(
              child: SizedBox(
                height: MediaQuery.of(context).viewInsets.bottom,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StickyFilterDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double minHeight;
  final double maxHeight;

  _StickyFilterDelegate({
    required this.child,
    this.minHeight = 60.0,
    this.maxHeight = 60.0,
  });

  @override
  double get minExtent => minHeight;

  @override
  double get maxExtent => maxHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(_StickyFilterDelegate oldDelegate) {
    return oldDelegate.child != child ||
        oldDelegate.minHeight != minHeight ||
        oldDelegate.maxHeight != maxHeight;
  }
}
