import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class RankingService {
  static const String _key = 'game_rankings';

  // 保存紀錄
  static Future<void> saveRecord({
    required double score,
    required String difficulty,
    required String time,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final String? existingData = prefs.getString(_key);
    
    List<dynamic> rankings = existingData != null ? jsonDecode(existingData) : [];
    
    // 新增紀錄
    rankings.add({
      'score': score,
      'difficulty': difficulty,
      'time': time,
      'date': DateTime.now().toIso8601String(),
    });

    // 依照分數排序 (從高到低)，只保留前 10 名
    rankings.sort((a, b) => b['score'].compareTo(a['score']));
    if (rankings.length > 10) rankings = rankings.sublist(0, 10);

    await prefs.setString(_key, jsonEncode(rankings));
  }

  // 讀取紀錄 (給 MainMenu 使用)
  static Future<List<Map<String, dynamic>>> getRankings() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_key);
    if (data == null) return [];
    return List<Map<String, dynamic>>.from(jsonDecode(data));
  }
}