import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/payment_hold.dart';
import '../models/payment_hold_model.dart';

class PaymentLocalDataSource {
  SharedPreferences? _prefs;

  PaymentLocalDataSource([this._prefs]);

  Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  String _key(String userId) => 'active_payment_hold_$userId';

  Future<void> saveActiveHold(String userId, PaymentHold hold) async {
    final prefs = await _getPrefs();
    final model = PaymentHoldModel(
      holdId: hold.holdId,
      tracker: hold.tracker,
      checkoutUrl: hold.checkoutUrl,
      expiresAt: hold.expiresAt,
      amountPkr: hold.amountPkr,
      date: hold.date,
      slotTime: hold.slotTime,
      reservedMinutes: hold.reservedMinutes,
      estimatedAt: hold.estimatedAt,
      checkoutStatus: hold.checkoutStatus,
      retryAfterSeconds: hold.retryAfterSeconds,
      canResume: hold.canResume,
    );
    await prefs.setString(_key(userId), jsonEncode(model.toJson()));
  }

  Future<PaymentHold?> getActiveHold(String userId) async {
    final prefs = await _getPrefs();
    final jsonStr = prefs.getString(_key(userId));
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      final hold = PaymentHoldModel.fromJson(map);
      if (hold.isExpired) {
        await clearActiveHold(userId);
        return null;
      }
      return hold;
    } catch (_) {
      await clearActiveHold(userId);
      return null;
    }
  }

  Future<void> clearActiveHold(String userId) async {
    final prefs = await _getPrefs();
    await prefs.remove(_key(userId));
  }
}
