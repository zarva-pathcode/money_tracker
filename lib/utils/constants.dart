import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:hugeicons/hugeicons.dart';

class CategoryStyle {
  const CategoryStyle({
    required this.icon,
    required this.hugeIcon,
    required this.color,
  });
  final FaIconData icon;
  final List<List<dynamic>> hugeIcon;
  final Color color;
}

class Constants {
  // Menggunakan 'static' agar bisa dipanggil langsung tanpa membuat instance kelas
  static CategoryStyle getCategoryStyle(String category) {
    switch (category) {
      case 'Makanan':
        return const CategoryStyle(
          icon: FontAwesomeIcons.utensils,
          hugeIcon: HugeIcons.strokeRoundedRestaurant01,
          color: Color(0xFFFF8A65), // Coral Orange
        );
      case 'Transportasi':
        return const CategoryStyle(
          icon: FontAwesomeIcons.car,
          hugeIcon: HugeIcons.strokeRoundedCar01,
          color: Color(0xFF42A5F5), // Soft Blue
        );
      case 'Belanja':
        return const CategoryStyle(
          icon: FontAwesomeIcons.bagShopping,
          hugeIcon: HugeIcons.strokeRoundedShoppingBag01,
          color: Color(0xFFAB47BC), // Lilac Purple
        );
      case 'Hiburan':
        return const CategoryStyle(
          icon: FontAwesomeIcons.film,
          hugeIcon: HugeIcons.strokeRoundedFilm01,
          color: Color(0xFFEC407A), // Raspberry Pink
        );
      case 'Tagihan':
        return const CategoryStyle(
          icon: FontAwesomeIcons.fileInvoiceDollar,
          hugeIcon: HugeIcons.strokeRoundedInvoice01,
          color: Color(0xFF26A69A), // Teal Green
        );
      case 'Kesehatan':
        return const CategoryStyle(
          icon: FontAwesomeIcons.stethoscope,
          hugeIcon: HugeIcons.strokeRoundedStethoscope,
          color: Color(0xFFEF5350), // Soft Red
        );
      case 'Tabungan':
        return const CategoryStyle(
          icon: FontAwesomeIcons.piggyBank,
          hugeIcon: HugeIcons.strokeRoundedPiggyBank,
          color: Color(0xFFFFB74D), // Amber Orange
        );
      case 'Lainnya':
        return const CategoryStyle(
          icon: FontAwesomeIcons.ellipsis,
          hugeIcon: HugeIcons.strokeRoundedMoreHorizontal,
          color: Color(0xFF78909C), // Blue Grey
        );
      // Kategori Pemasukan
      case 'Gaji':
        return const CategoryStyle(
          icon: FontAwesomeIcons.moneyBillWave,
          hugeIcon: HugeIcons.strokeRoundedMoney03,
          color: Color(0xFF43A047), // Green
        );
      case 'Bonus':
        return const CategoryStyle(
          icon: FontAwesomeIcons.gift,
          hugeIcon: HugeIcons.strokeRoundedGift,
          color: Color(0xFF81C784), // Light Green
        );
      case 'Investasi':
        return const CategoryStyle(
          icon: FontAwesomeIcons.chartLine,
          hugeIcon: HugeIcons.strokeRoundedChartIncrease,
          color: Color(0xFF00897B), // Teal
        );
      default:
        return const CategoryStyle(
          icon: FontAwesomeIcons.layerGroup,
          hugeIcon: HugeIcons.strokeRoundedLayers01,
          color: Color(0xFFBDBDBD), // Grey
        );
    }
  }

  static const List<String> expenseCategories = [
    'Makanan',
    'Transportasi',
    'Belanja',
    'Hiburan',
    'Tagihan',
    'Kesehatan',
    'Tabungan',
    'Lainnya',
  ];

  static const String savingsCategory = 'Tabungan';

  static bool isSavingsCategory(String category) => category == savingsCategory;

  /// Kategori yang boleh dipilih pada form transaksi manual.
  /// `Tabungan` hanya untuk ledger sistem yang selalu membawa `planId`.
  static const List<String> manualExpenseCategories = [
    'Makanan',
    'Transportasi',
    'Belanja',
    'Hiburan',
    'Tagihan',
    'Kesehatan',
    'Lainnya',
  ];

  static const List<String> incomeCategories = [
    'Gaji',
    'Bonus',
    'Investasi',
    'Lainnya',
  ];

  static const List<String> manualIncomeCategories = incomeCategories;

  static const List<String> categories = [
    'Semua Kategori',
    ...expenseCategories,
    ...incomeCategories,
  ];

  static const List<String> months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> amountFilters = [
    'Terbaru',
    'Terlama',
    'Terbesar',
    'Terkecil',
  ];

  static List<FaIconData> get planIcons => [
    FontAwesomeIcons.house,
    FontAwesomeIcons.car,
    FontAwesomeIcons.laptop,
    FontAwesomeIcons.plane,
    FontAwesomeIcons.graduationCap,
    FontAwesomeIcons.heart,
    FontAwesomeIcons.mobileScreen,
    FontAwesomeIcons.motorcycle,
    FontAwesomeIcons.piggyBank,
    FontAwesomeIcons.cartShopping,
    FontAwesomeIcons.bowlFood,
    FontAwesomeIcons.film,
  ];

  static FaIconData getPlanIcon(int codePoint) {
    try {
      return planIcons.firstWhere((icon) => icon.codePoint == codePoint);
    } catch (e) {
      return FontAwesomeIcons.circleQuestion;
    }
  }

  static String getCategoryEmoji(String category) {
    switch (category) {
      case 'Makanan':
        return '\u{1F37D}';
      case 'Transportasi':
        return '\u{1F697}';
      case 'Belanja':
        return '\u{1F6D2}';
      case 'Hiburan':
        return '\u{1F3AC}';
      case 'Tagihan':
        return '\u{1F4C4}';
      case 'Kesehatan':
        return '\u{1F48A}';
      case 'Tabungan':
        return '\u{1F4B0}';
      case 'Gaji':
        return '\u{1F4B5}';
      case 'Bonus':
        return '\u{1F381}';
      case 'Investasi':
        return '\u{1F4C8}';
      default:
        return '\u{1F4CB}';
    }
  }

  static String colorHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

// --- ENUMS ---
enum TimeFilter {
  today,
  last7Days,
  thisMonth,
  last3Months,
  last6Months,
  thisYear,
  allTime,
}

enum SortFilter { newest, oldest, largest, smallest }

enum MonthFilter {
  januari,
  februari,
  maret,
  april,
  mei,
  juni,
  juli,
  agustus,
  september,
  oktober,
  november,
  desember,
  all,
}
