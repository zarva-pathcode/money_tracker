import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:money_tracker/shared/widgets/filter_bottom_sheet.dart';
import 'package:money_tracker/shared/widgets/month_filter_selector.dart';
import 'package:provider/provider.dart';
import 'package:money_tracker/providers/expense_provider.dart';
import 'package:money_tracker/services/notification_service.dart';
import '../widgets/home_hero_card.dart';
import '../widgets/today_budget_card.dart';
import '../widgets/transaction_list_view.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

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

  /// Auto-center viewport ke search bar dengan SATU animasi mulus.
  /// Offset dihitung presisi via [RenderAbstractViewport.getOffsetToReveal]
  /// dikurangi tinggi header sticky — tanpa jumpTo/animasi ganda pemicu glitch.
  void _onSearchFocusChange() {
    if (!_searchFocusNode.hasFocus) return;
    // Tunda hingga keyboard + spacer selesai layout agar geometry valid.
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted || !_scrollController.hasClients) return;
      final targetCtx = _searchBarKey.currentContext;
      if (targetCtx == null || !targetCtx.mounted) return;
      final renderObject = targetCtx.findRenderObject();
      if (renderObject == null) return;
      const stickyHeaderHeight = 116.0; // AppBar 56 + filter sticky 60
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

  /// Sapaan dinamis berdasarkan jam: Pagi / Siang / Sore / Malam.
  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 19) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  @override
  Widget build(BuildContext context) {
    // Tanpa Scaffold ganda — keyboard insets dikelola satu pintu oleh
    // Scaffold di MainScreen agar tidak terjadi perhitungan ganda.
    return Stack(
      children: [
          Consumer<ExpenseProvider>(
            builder: (context, provider, child) {
              return CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // 1. AppBar sapaan dinamis + tanggal hari ini
                  SliverAppBar(
                    systemOverlayStyle: SystemUiOverlayStyle.dark,
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    expandedHeight: 56.0, // Hanya tinggi toolbar standar
                    floating: false,
                    pinned: true,
                    elevation: 0,
                    centerTitle: false, // Judul rata kiri
                    titleSpacing: 20,
                    title: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _greeting(),
                          style: const TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          DateFormat(
                            'EEEE, d MMMM yyyy',
                            'id_ID',
                          ).format(DateTime.now()),
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontWeight: FontWeight.w500,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      // Badge jumlah transaksi bulan berjalan
                      Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${provider.expenses.length} transaksi',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // 2. Hero Card — di luar SliverAppBar agar shadow tidak ter-clip
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      child: HomeHeroCard(
                        showKekayaanMode: _showKekayaanMode,
                        onModeChanged:
                            (value) =>
                                setState(() => _showKekayaanMode = value),
                      ),
                    ),
                  ),

                  // 2b. Smart Daily Budget Allowance Card
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
                      child: TodayBudgetCard(),
                    ),
                  ),

                  // 3. Sticky Filter Bar
                  // 3. STICKY HEADER (Filter Icon + Month Badges)
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _StickyFilterDelegate(
                      minHeight: 60.0,
                      maxHeight: 60.0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withValues(alpha: 0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            // A. Tombol Filter Lanjutan
                            Container(
                              margin: const EdgeInsets.only(right: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: IconButton(
                                icon: const FaIcon(
                                  FontAwesomeIcons.sliders,
                                  size: 18,
                                  color: Colors.black87,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 44,
                                  minHeight: 44,
                                ),
                                padding: EdgeInsets.zero,
                                tooltip: 'Filter Lanjutan',
                                onPressed: () {
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder:
                                        (context) => const FilterBottomSheet(),
                                  );
                                },
                              ),
                            ),

                            // B. Garis Pemisah
                            Container(
                              width: 1,
                              height: 24,
                              color: Colors.grey.shade300,
                            ),

                            // C. Badge Bulan (Widget Baru yang Auto-Scroll)
                            Expanded(
                              // UBAH DISINI: Panggil Class MonthFilterSelector
                              child: MonthFilterSelector(
                                provider: provider,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 4. Search Bar
                  SliverToBoxAdapter(
                    child: Padding(
                      key: _searchBarKey,
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                      child: TextField(
                        controller: _searchController,
                        focusNode: _searchFocusNode,
                        // Scroll otomatis bawaan Flutter saat fokus: tempatkan
                        // search bar 130px dari atas (di bawah AppBar 56 +
                        // filter sticky 60) dalam 1 transisi mulus sinkron
                        // dengan naiknya keyboard — tanpa animasi manual ganda.
                        scrollPadding: const EdgeInsets.only(
                          top: 130.0,
                          bottom: 20.0,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Cari transaksi...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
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
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(vertical: 0),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[200]!),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[200]!),
                          ),
                        ),
                        style: const TextStyle(fontSize: 14),
                        onChanged: (v) => provider.setSearchQuery(v),
                      ),
                    ),
                  ),

                  // 5. List Transaksi
                  TransactionListView(expenses: provider.expenses),

                  // 6. Spacer dinamis setinggi keyboard — menambah ruang
                  // scroll saat keyboard terbuka walau item sedikit/kosong,
                  // sehingga search bar selalu bisa digeser ke atas.
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: MediaQuery.of(context).viewInsets.bottom,
                    ),
                  ),

                  // Padding bawah untuk FAB
                ],
              );
            },
          ),
        ],
      );
  }
}

class _StickyFilterDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double minHeight; // Property baru
  final double maxHeight; // Property baru

  _StickyFilterDelegate({
    required this.child,
    this.minHeight = 70.0, // Default height jika tidak diisi
    this.maxHeight = 70.0, // Default height jika tidak diisi
  });

  @override
  double get minExtent => minHeight; // Gunakan variable

  @override
  double get maxExtent => maxHeight; // Gunakan variable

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
