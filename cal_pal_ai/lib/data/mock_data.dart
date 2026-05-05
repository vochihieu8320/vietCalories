import 'package:flutter/material.dart';

class MockUser {
  static const name = 'Oliver';
  static const initials = 'OH';
  static const targetCalories = 2000;
  static const targetProtein = 150;
  static const targetCarbs = 220;
  static const targetFat = 65;
  static const targetWater = 2500;

  static const todayCalories = 1240;
  static const todayProtein = 62;
  static const todayCarbs = 140;
  static const todayFat = 38;
  static const todayWater = 1500;
  static const todayBurned = 420;

  static const streak = 12;
  static const freezes = 2;
}

class FoodItem {
  final String id;
  final String name;
  final String sub;
  final int kcal;
  final String per;
  final Color color;
  final String emoji;
  final int p;
  final int c;
  final double f;
  final bool fav;
  final bool recent;

  const FoodItem({
    required this.id,
    required this.name,
    required this.sub,
    required this.kcal,
    required this.per,
    required this.color,
    required this.emoji,
    required this.p,
    required this.c,
    required this.f,
    this.fav = false,
    this.recent = false,
  });
}

const foods = <FoodItem>[
  FoodItem(id: 'salmon', name: 'Salmon Fillet', sub: 'Atlantic · Grilled', kcal: 208, per: '100g', color: Color(0xFFFFE4D4), emoji: '🐟', p: 22, c: 0, f: 12, fav: true),
  FoodItem(id: 'rice', name: 'Brown Rice', sub: 'Cooked · 1 cup', kcal: 216, per: '195g', color: Color(0xFFF4EBDA), emoji: '🍚', p: 5, c: 45, f: 2),
  FoodItem(id: 'avocado', name: 'Avocado', sub: '½ fruit', kcal: 120, per: '100g', color: Color(0xFFDAEFC7), emoji: '🥑', p: 2, c: 6, f: 11, fav: true),
  FoodItem(id: 'chicken', name: 'Chicken Breast', sub: 'Grilled · Skinless', kcal: 165, per: '100g', color: Color(0xFFFBE4D0), emoji: '🍗', p: 31, c: 0, f: 3.6, recent: true),
  FoodItem(id: 'yogurt', name: 'Greek Yogurt', sub: '0% fat · Plain', kcal: 82, per: '150g', color: Color(0xFFF0ECDD), emoji: '🥛', p: 15, c: 6, f: 0.3),
  FoodItem(id: 'banana', name: 'Banana', sub: '1 medium', kcal: 89, per: '118g', color: Color(0xFFFFF4CF), emoji: '🍌', p: 1, c: 23, f: 0.3),
  FoodItem(id: 'oats', name: 'Oatmeal', sub: 'Rolled oats · 1/2 cup', kcal: 154, per: '40g', color: Color(0xFFF0E6D0), emoji: '🥣', p: 5, c: 27, f: 2.5),
  FoodItem(id: 'eggs', name: 'Scrambled Eggs', sub: '2 large · Butter', kcal: 204, per: '100g', color: Color(0xFFFFF1B8), emoji: '🍳', p: 14, c: 2, f: 15, recent: true),
  FoodItem(id: 'sweetpotato', name: 'Sweet Potato', sub: 'Baked · Medium', kcal: 112, per: '130g', color: Color(0xFFFFD9B3), emoji: '🍠', p: 2, c: 26, f: 0.1),
  FoodItem(id: 'spinach', name: 'Spinach Salad', sub: 'Fresh · 2 cups', kcal: 14, per: '60g', color: Color(0xFFD6EFC6), emoji: '🥬', p: 2, c: 2, f: 0.2),
  FoodItem(id: 'almonds', name: 'Almonds', sub: 'Raw · 23 pieces', kcal: 164, per: '28g', color: Color(0xFFF0E0C4), emoji: '🥜', p: 6, c: 6, f: 14),
  FoodItem(id: 'coffee', name: 'Coffee, Black', sub: '1 cup · Brewed', kcal: 2, per: '240ml', color: Color(0xFFE8D9C1), emoji: '☕', p: 0, c: 0, f: 0),
];

class DiaryItem {
  final String name;
  final int kcal;
  final String qty;
  final int p;
  final int c;
  final double f;
  final String emoji;
  final Color color;
  final bool photo;
  const DiaryItem({
    required this.name,
    required this.kcal,
    required this.qty,
    required this.p,
    required this.c,
    required this.f,
    required this.emoji,
    required this.color,
    this.photo = false,
  });
}

class DiaryEntry {
  final String meal;
  final String time;
  final List<DiaryItem> items;
  const DiaryEntry({required this.meal, required this.time, required this.items});
}

const diary = <DiaryEntry>[
  DiaryEntry(meal: 'breakfast', time: '8:14 AM', items: [
    DiaryItem(name: 'Oatmeal with Blueberries', kcal: 320, qty: '1 bowl', p: 10, c: 54, f: 6, emoji: '🥣', color: Color(0xFFF0E6D0)),
    DiaryItem(name: 'Greek Yogurt', kcal: 100, qty: '150g', p: 17, c: 6, f: 0, emoji: '🥛', color: Color(0xFFF0ECDD)),
  ]),
  DiaryEntry(meal: 'lunch', time: '12:47 PM', items: [
    DiaryItem(name: 'Chicken Rice Bowl', kcal: 620, qty: '1 bowl', p: 42, c: 65, f: 18, emoji: '🍱', color: Color(0xFFFBE4D0), photo: true),
    DiaryItem(name: 'Avocado', kcal: 120, qty: '½ fruit', p: 2, c: 6, f: 11, emoji: '🥑', color: Color(0xFFDAEFC7)),
  ]),
  DiaryEntry(meal: 'snack', time: '3:20 PM', items: [
    DiaryItem(name: 'Almonds', kcal: 80, qty: '14 pieces', p: 3, c: 3, f: 7, emoji: '🥜', color: Color(0xFFF0E0C4)),
  ]),
];

const weekKcal = <int>[1820, 1920, 2080, 1750, 1950, 2020, 1240];
const weekDays = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];
const weekAdherence = <int>[92, 88, 104, 76, 95, 102, 62];

class Badge {
  final String id;
  final String name;
  final String desc;
  final String emoji;
  final bool earned;
  final Color color;
  final double progress;
  const Badge({
    required this.id,
    required this.name,
    required this.desc,
    required this.emoji,
    required this.earned,
    required this.color,
    this.progress = 0,
  });
}

const badges = <Badge>[
  Badge(id: 'firstlog', name: 'First Bite', desc: 'Logged your first food', emoji: '🥄', earned: true, color: Color(0xFFE7F4E8)),
  Badge(id: 'week', name: 'Week Warrior', desc: '7-day streak', emoji: '🔥', earned: true, color: Color(0xFFFFEFE0)),
  Badge(id: 'snap', name: 'Snap Happy', desc: '10 photo logs', emoji: '📸', earned: true, color: Color(0xFFE6EEF8)),
  Badge(id: 'hydrate', name: 'Hydrated', desc: 'Hit water goal 5 days', emoji: '💧', earned: true, color: Color(0xFFE0F2F7)),
  Badge(id: 'protein', name: 'Protein Pro', desc: 'Protein goal 7 days', emoji: '💪', earned: true, color: Color(0xFFF6E6F5)),
  Badge(id: 'month', name: 'Month Master', desc: '30-day streak', emoji: '🏆', earned: false, color: Color(0xFFFEF0D1), progress: 0.4),
  Badge(id: 'photomatic', name: 'Photomatic', desc: '50 photo logs', emoji: '⚡', earned: false, color: Color(0xFFEAE6FA), progress: 0.28),
  Badge(id: 'early', name: 'Early Bird', desc: 'Log breakfast 10 days by 9 AM', emoji: '🌅', earned: false, color: Color(0xFFFDEFD9), progress: 0.6),
  Badge(id: 'balance', name: 'In Balance', desc: 'Hit all macros 5 days', emoji: '⚖️', earned: false, color: Color(0xFFE7F4E8), progress: 0.2),
];

class Insight {
  final int id;
  final String type;
  final String title;
  final String body;
  final String tag;
  final String emoji;
  const Insight({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.tag,
    required this.emoji,
  });
}

const insights = <Insight>[
  Insight(id: 1, type: 'win', title: "You're 6 days into your streak — nice one!",
      body: 'Your weekday mornings are consistent. Weekends are where logs slip.',
      tag: 'Pattern', emoji: '🔥'),
  Insight(id: 2, type: 'tip', title: 'Protein comes in late',
      body: 'You average 18g protein before noon. Swapping breakfast toast for eggs adds ~14g.',
      tag: 'Nudge', emoji: '💡'),
  Insight(id: 3, type: 'win', title: 'You crushed Tuesday',
      body: '104% macro adherence and hit your water goal. This is your pattern — want to repeat?',
      tag: 'Reflect', emoji: '🌟'),
];

class CoachMessage {
  final String role;
  final String text;
  final List<String> chips;
  const CoachMessage({required this.role, required this.text, this.chips = const []});
}

const coachChat = <CoachMessage>[
  CoachMessage(role: 'coach', text: "Morning, Oliver ☀️ You had a great Tuesday. Want to plan today around that?"),
  CoachMessage(role: 'user', text: "I've got a late dinner planned. How do I budget?"),
  CoachMessage(
    role: 'coach',
    text:
        "Easy — you have 1,240 kcal left. Aim for ~400 at lunch and keep ~800 for dinner. Protein's running low, so grab something with chicken or fish at lunch.",
    chips: ['Show lunch ideas', 'Adjust for workout'],
  ),
];
