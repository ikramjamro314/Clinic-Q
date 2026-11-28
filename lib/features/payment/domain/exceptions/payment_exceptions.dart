import '../entities/payment_hold.dart';

abstract class PaymentException implements Exception {
  final String message;
  const PaymentException(this.message);

  @override
  String toString() => message;
}

class HoldExistsException extends PaymentException {
  final PaymentHold existingHold;

  const HoldExistsException({
    required this.existingHold,
    String message = 'You already have an active reservation for this doctor. Please resume or complete checkout.',
  }) : super(message);
}

class QueueFullException extends PaymentException {
  const QueueFullException([super.message = 'The doctor queue is full for this date. No additional tokens can be booked.']);
}

class ShiftLimitReachedException extends PaymentException {
  const ShiftLimitReachedException([super.message = "The doctor's schedule for this date is full. Please pick an upcoming date."]);
}

class ShiftEndedException extends PaymentException {
  const ShiftEndedException([super.message = "The doctor's shift for this date has ended. Please pick an upcoming date."]);
}

class SlotTakenException extends PaymentException {
  const SlotTakenException([super.message = 'This slot was just booked or held by another patient. Please try again.']);
}

class SlotUnavailableException extends PaymentException {
  const SlotUnavailableException([super.message = 'The queue capacity for this date is currently unavailable.']);
}

class PaymentNotRequiredException extends PaymentException {
  const PaymentNotRequiredException([super.message = 'This clinic does not require online payment. Please proceed with standard booking.']);
}

class RateLimitExceededException extends PaymentException {
  const RateLimitExceededException([super.message = 'Too many reservation attempts. Please wait a moment before trying again.']);
}

class CheckoutFailedException extends PaymentException {
  const CheckoutFailedException([super.message = 'Safepay checkout setup failed. Please try again.']);
}

class PaymentNotActionableException extends PaymentException {
  const PaymentNotActionableException([
    super.message = 'This payment reservation has expired or is no longer payable. Please start a new booking.',
  ]);
}

class PaymentGenericException extends PaymentException {
  final String? code;
  const PaymentGenericException(super.message, {this.code});
}
