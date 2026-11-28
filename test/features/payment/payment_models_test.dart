import 'package:clinic_q/features/payment/data/models/doctor_slots_data_model.dart';
import 'package:clinic_q/features/payment/data/models/payment_hold_model.dart';
import 'package:clinic_q/features/payment/data/models/payment_status_model.dart';
import 'package:clinic_q/features/payment/domain/exceptions/payment_exceptions.dart';
import 'package:clinic_q/features/payment/domain/utils/payment_security_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Payment Models & Parsing Test', () {
    test('DoctorSlotsDataModel parses capacity, ETA, and availability properly', () {
      final json = {
        'doctorId': 'doc_123',
        'date': '2026-11-25',
        'amountPkr': 1500,
        'onlinePaymentRequired': true,
        'canBook': true,
        'availableTokens': 12,
        'consultationMinutes': 15,
        'estimatedWaitMinutes': 45,
        'estimatedAt': '2026-11-25T09:45:00.000Z',
        'slots': [],
      };

      final model = DoctorSlotsDataModel.fromJson(json);
      expect(model.doctorId, 'doc_123');
      expect(model.amountPkr, 1500);
      expect(model.onlinePaymentRequired, true);
      expect(model.canBook, true);
      expect(model.availableTokens, 12);
      expect(model.consultationMinutes, 15);
      expect(model.estimatedWaitMinutes, 45);
      expect(model.hasCapacity, true);
      expect(model.estimatedAt != null, true);
      expect(model.formattedEstimatedTime != null, true);
    });

    test('PaymentHoldModel calculates expiration and reservedMinutes mapping', () {
      final now = DateTime.now();
      final futureTime = now.add(const Duration(minutes: 5));

      final hold = PaymentHoldModel(
        holdId: 'hold_abc',
        tracker: 'track_123',
        checkoutUrl: 'https://sandbox.api.getsafepay.com/checkout/123',
        expiresAt: futureTime,
        amountPkr: 1500,
        date: '2026-11-25',
        reservedMinutes: 5,
        estimatedAt: DateTime.parse('2026-11-25T09:45:00.000Z'),
      );

      expect(hold.isExpired, false);
      expect(hold.reservedMinutes, 5);
      expect(hold.formattedEstimatedTime != null, true);

      final json = hold.toJson();
      final parsed = PaymentHoldModel.fromJson(json);
      expect(parsed.holdId, 'hold_abc');
      expect(parsed.tracker, 'track_123');
      expect(parsed.amountPkr, 1500);
      expect(parsed.reservedMinutes, 5);
    });

    test('PaymentStatusModel handles paid, estimatedAt, and rebooked correctly', () {
      final paidJson = {
        'status': 'paid',
        'tokenNumber': 1,
        'tokenId': 'token_999',
        'appointmentId': 'apt_999',
        'date': '2026-11-25',
        'amountPkr': 1500,
        'resolution': 'rebooked',
        'resolvedAt': '2026-11-25T04:00:00.000Z',
        'estimatedAt': '2026-11-25T09:45:00.000Z',
        'reservedMinutes': 5,
      };

      final paidStatus = PaymentStatusModel.fromJson(paidJson);
      expect(paidStatus.isPaid, true);
      expect(paidStatus.tokenNumber, 1);
      expect(paidStatus.isRebooked, true);
      expect(paidStatus.needsAttention, false);
      expect(paidStatus.reservedMinutes, 5);
      expect(paidStatus.formattedEstimatedTime != null, true);

      final attentionJson = {
        'status': 'needs_attention',
        'amountPkr': 1500,
        'resolution': 'manual_refund_notified',
      };

      final attentionStatus = PaymentStatusModel.fromJson(attentionJson);
      expect(attentionStatus.needsAttention, true);
      expect(attentionStatus.isManualRefundNotified, true);
      expect(attentionStatus.isPaid, false);
    });

    test('HoldExistsException preserves existing hold data for seamless resumption', () {
      final hold = PaymentHoldModel(
        holdId: 'hold_existing',
        tracker: 'track_old',
        checkoutUrl: 'https://sandbox.checkout.url',
        expiresAt: DateTime.now().add(const Duration(minutes: 3)),
        amountPkr: 1500,
        date: '2026-11-25',
        reservedMinutes: 5,
      );

      final exception = HoldExistsException(existingHold: hold);
      expect(exception.existingHold.holdId, 'hold_existing');
      expect(exception.existingHold.tracker, 'track_old');
      expect(exception.existingHold.reservedMinutes, 5);
    });

    test('PaymentHoldModel parses preparing status and retryAfterSeconds', () {
      final json = {
        'holdId': '35e27ae9-004b-4a29-b7e2-6197ced7d153',
        'tracker': null,
        'checkoutUrl': null,
        'checkoutStatus': 'preparing',
        'canResume': true,
        'expiresAt': '2026-11-27T12:19:10.591896+00:00',
        'amountPkr': 2000,
        'date': '2026-11-28',
        'slotTime': '20:15:00',
        'reservedMinutes': 15,
        'estimatedAt': '2026-11-28T15:15:00+00:00',
        'retryAfterSeconds': 15,
      };

      final model = PaymentHoldModel.fromJson(json);
      expect(model.holdId, '35e27ae9-004b-4a29-b7e2-6197ced7d153');
      expect(model.tracker, null);
      expect(model.checkoutUrl, null);
      expect(model.checkoutStatus, 'preparing');
      expect(model.retryAfterSeconds, 15);
      expect(model.canResume, true);
      expect(model.isPreparingCheckout, true);
    });

    test('PaymentSecurityUtils properly redacts passport token queries', () {
      const sensitiveUrl =
          'https://sandbox.api.getsafepay.com/checkout/pay?beacon=sec_test_123&passport=pass_xyz789';
      final sanitized = PaymentSecurityUtils.sanitizeUrl(sensitiveUrl);
      expect(sanitized, 'https://sandbox.api.getsafepay.com/checkout/pay?[REDACTED]');
      expect(sanitized.contains('pass_xyz789'), false);
      expect(sanitized.contains('sec_test_123'), false);

      final payload = {
        'success': true,
        'data': {
          'holdId': 'hold_1',
          'checkoutUrl': sensitiveUrl,
          'passportToken': 'secret_token_12345678901234567890',
        },
      };

      final redacted = PaymentSecurityUtils.redactPayload(payload) as Map<String, dynamic>;
      final data = redacted['data'] as Map<String, dynamic>;
      expect(data['checkoutUrl'], 'https://sandbox.api.getsafepay.com/checkout/pay?[REDACTED]');
      expect(data['passportToken'], '[REDACTED]');
    });

    test('PaymentNotActionableException produces clear user-facing explanation', () {
      const ex = PaymentNotActionableException();
      expect(ex.message.contains('expired or is no longer payable'), true);
      expect(ex.toString(), ex.message);
    });
  });
}
