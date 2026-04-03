import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Formatting utilities for the entire app
class Formatters {
  Formatters._();

  static final _currencyFormat = NumberFormat.currency(
    locale: 'es_ES',
    symbol: '€',
    decimalDigits: 2,
  );

  static final _compactCurrencyFormat = NumberFormat.compactCurrency(
    locale: 'es_ES',
    symbol: '€',
    decimalDigits: 1,
  );

  static final _percentFormat = NumberFormat.decimalPercentPattern(
    locale: 'es_ES',
    decimalDigits: 1,
  );

  static final _dateFormat = DateFormat('dd/MM/yyyy');
  static final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
  static final _monthYearFormat = DateFormat('MMMM yyyy', 'es_ES');
  static final _dayMonthFormat = DateFormat('d MMM', 'es_ES');
  static final _timeFormat = DateFormat('HH:mm');

  /// Format as currency: 1.234,56 €
  static String currency(double amount) {
    return _currencyFormat.format(amount);
  }

  /// Format as compact currency: 1,2K €
  static String currencyCompact(double amount) {
    return _compactCurrencyFormat.format(amount);
  }

  /// Format as signed currency: +1.234,56 € or -500,00 €
  static String currencySigned(double amount) {
    final prefix = amount >= 0 ? '+' : '';
    return '$prefix${_currencyFormat.format(amount)}';
  }

  /// Format as percentage: 45,2%
  static String percent(double value) {
    return _percentFormat.format(value);
  }

  /// Format as percentage from 0-100 value: 45,2%
  static String percentFromInt(double value) {
    return '${value.toStringAsFixed(1)}%';
  }

  /// Format date: 25/03/2026
  static String date(DateTime date) {
    return _dateFormat.format(date);
  }

  /// Format datetime: 25/03/2026 14:30
  static String dateTime(DateTime dateTime) {
    return _dateTimeFormat.format(dateTime);
  }

  /// Format month year: marzo 2026
  static String monthYear(DateTime date) {
    return _monthYearFormat.format(date);
  }

  /// Format day month: 25 mar
  static String dayMonth(DateTime date) {
    return _dayMonthFormat.format(date);
  }

  /// Format time: 14:30
  static String time(DateTime dateTime) {
    return _timeFormat.format(dateTime);
  }

  /// Relative date: Hoy, Ayer, Hace 3 días, 25/03/2026
  static String relativeDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;

    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    if (diff <= 7) return 'Hace $diff días';
    return Formatters.date(date);
  }

  /// Get color for amount (green for positive, pink for negative)
  static Color amountColor(double amount) {
    if (amount > 0) return const Color(0xFF10B981);
    if (amount < 0) return const Color(0xFFEC4899);
    return const Color(0xFFF1F5F9);
  }
}
