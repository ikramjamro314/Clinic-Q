import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/faq_item.dart';
import '../../domain/repositories/content_repository.dart';

class ContentRepositoryImpl implements ContentRepository {
  @override
  Future<String> getPrivacyPolicy() async {
    // TODO: replace with supabase.from('app_content').select().eq('type', 'privacy_policy').single() once content table exists
    return '''
ClinicQ Privacy Policy
Last updated: August 2026

1. Introduction
Welcome to ClinicQ. We are committed to protecting your personal data and your privacy. This Privacy Policy explains how ClinicQ ("we", "us", or "our") collects, uses, discloses, and safeguards your information when you use our mobile application and related healthcare appointment booking and clinic-queue-tracking services.

2. Information We Collect
We collect information that you provide directly to us:
• Personal Identity: Name, email address, phone number, date of birth, and gender.
• Health & Appointment Data: Appointment history, preferred clinics, booked doctor details, and check-in times.
• Device & Location: IP address, device operating system version, and location data (specifically to help you find nearby clinics).

3. How We Use Your Information
We use your information to:
• Facilitate appointment bookings and real-time clinic queue tracking.
• Send essential reminders, notifications, and updates regarding your appointments.
• Improve our services, UI design, and application performance.
• Maintain security, prevent fraud, and comply with legal requirements.

4. Data Sharing and Disclosure
We share your information only under the following conditions:
• Healthcare Providers: With the clinics and doctors you schedule appointments with, so they can deliver care.
• Under No Circumstances do we sell, trade, or rent your personal information to third parties for marketing purposes.
• Legal Compliance: If required by law, court order, or government regulation.

5. Data Security
Your personal details are stored using secure Supabase database instances. We apply:
• Transport Layer Security (TLS/HTTPS) for all data in transit.
• Industry-standard encryption algorithms for data at rest.
• Row-Level Security (RLS) policies within Supabase to ensure that only authorized users can read or edit their own profile data.

6. Your Rights
You have the right to access, update, correct, or request the deletion of your personal data at any time via the Edit Profile screen or by contacting our support team.

7. Children's Privacy
ClinicQ is not intended for use by individuals under the age of 13. If we become aware that we have collected personal data from a child under 13 without verification of parental consent, we will delete that data immediately.

8. Contact Us
For any questions about this Privacy Policy, please contact our privacy compliance officer at support@clinicq.com.
''';
  }

  @override
  Future<List<FaqItem>> getFaqList() async {
    // TODO: replace with supabase.from('faqs').select() once content table exists
    return const [
      FaqItem(
        id: '1',
        question: 'How do I book an appointment?',
        answer: 'You can book an appointment by selecting a clinic or doctor from the home screen, choosing a preferred time slot or token from their schedule, entering patient details, and confirming the booking.',
      ),
      FaqItem(
        id: '2',
        question: 'How do I find a doctor near me?',
        answer: 'Use the search filter on the Doctors tab to sort by proximity, or grant location permissions to display clinics sorted by distance from your current location on the Clinics screen.',
      ),
      FaqItem(
        id: '3',
        question: 'How does live queue tracking work?',
        answer: 'Once you book an appointment and check in, you can monitor the live queue progress on the Tracking tab. It displays the current active token number, approximate waiting time, and sends push notifications when your turn approaches.',
      ),
      FaqItem(
        id: '4',
        question: 'Can I cancel an appointment, and will I get a refund?',
        answer: 'You can cancel your appointment token anytime from the live tracking screen. However, the consultation fee is strictly non-refundable because your booking reserved a dedicated slot in the doctor\'s schedule that could not be given to another patient.',
      ),
      FaqItem(
        id: '5',
        question: 'How do I add a doctor or clinic to my Interest List?',
        answer: 'Open the profile screen of any doctor or clinic and tap the bookmark/save icon in the top right app bar. It will turn solid and immediately be added to your Interest List, which you can access anytime from your profile.',
      ),
      FaqItem(
        id: '6',
        question: 'Is my personal data secure?',
        answer: 'Absolutely. We use Supabase-backed storage with Row-Level Security (RLS) to ensure that only you can access your profile information. All communication between the app and the servers is encrypted using TLS.',
      ),
      FaqItem(
        id: '7',
        question: 'What do I do if I can\'t sign in?',
        answer: 'Ensure that you are connected to the internet and using the registered email address. You can trigger an OTP verification code code to verify your identity and restore access to your account.',
      ),
      FaqItem(
        id: '8',
        question: 'Why is the consultation fee non-refundable?',
        answer: 'To keep queues fast and fair, booking a token reserves an exclusive consultation slot with the doctor. Once booked, that spot is locked for you and cannot be offered to other waiting patients. Holding this dedicated capacity means fees are non-refundable if you cancel or miss your turn.',
      ),
      FaqItem(
        id: '9',
        question: 'What payment methods does ClinicQ support?',
        answer: 'All payments are handled securely through Safepay. You can pay using your Visa or Mastercard (credit/debit), or popular local mobile wallets like Easypaisa and JazzCash.',
      ),
      FaqItem(
        id: '10',
        question: 'What happens if the doctor or clinic cancels my appointment?',
        answer: 'If a doctor is called away for an emergency, cancels their shift, or the clinic closes unexpectedly, you will never lose your money. The clinic will arrange an immediate priority rebooking or initiate a 100% full refund back to your payment method.',
      ),
      FaqItem(
        id: '11',
        question: 'Why is there a 5-minute timer during checkout?',
        answer: 'When you tap to book, we hold your spot in the queue for 5 minutes so no one else takes it while you enter payment details. If you exit or the timer runs out, the spot is simply released with zero charge to your card.',
      ),
      FaqItem(
        id: '12',
        question: 'What if my payment went through but I didn\'t see my token?',
        answer: 'Don\'t worry! Payment gateways sometimes take 1-2 minutes to finish syncing. If money was deducted, our server automatically confirms the payment and issues your token. You can view it under Appointments history or refresh the Tracking screen.',
      ),
    ];
  }

  @override
  Future<String> getTermsOfUse() async {
    return '''
ClinicQ Terms of Use
Last updated: November 2026

Please read these Terms of Use carefully before using the ClinicQ mobile application. By accessing or using our services, you agree to be bound by these terms.

1. Services Provided
ClinicQ provides an online queue token reservation and real-time waiting list tracking system for partner clinics and independent medical practitioners. ClinicQ is a queue facilitation platform; we do not provide direct medical diagnoses, treatment, or emergency services. In a medical emergency, please contact your nearest hospital emergency department immediately.

2. User Accounts
You must provide accurate, complete, and current information when creating your account. You are responsible for safeguarding your login credentials and for all activities that occur under your account.

3. Acceptable Use
You agree not to disrupt the platform, spam bookings, or use automated scripts to manipulate token queues. We reserve the right to suspend or terminate accounts that abuse the reservation system.

4. Payment and Consultation Fees
• Advance Online Payment: Token reservations require prepayment of the consultation fee via our authorized payment partner, Safepay.
• Currency and Processing: All prices are denominated in Pakistani Rupees (PKR) and include applicable platform processing costs.
• Security: ClinicQ never handles or stores sensitive cardholder details or bank passwords. All payments comply with PCI-DSS standards.

5. Cancellations and Non-Refundable Policy
• Non-Refundable Token Fees: Every issued token locks a reserved consultation duration in the doctor's queue that cannot be re-allocated. Consequently, consultation fees paid online are strictly non-refundable upon token issuance.
• Patient Cancellations: If you choose to cancel your appointment, your spot in the queue will be released to reduce waiting time for other patients, but no monetary refund will be issued.
• Clinic / Doctor Cancellations: If a doctor or clinic cancels a session, patients will be offered an immediate priority rebooking or a full 100% refund.
''';
  }

  @override
  Future<String> getPaymentAndRefundPolicy() async {
    return '''
ClinicQ Payment and Refund Policy
Last updated: November 2026

At ClinicQ, our mission is to eliminate painful waiting room delays and make medical visits predictable, smooth, and fair for both patients and healthcare providers.

1. Online Prepayment
To ensure that queue tokens reflect real, committed patients and avoid phantom no-shows, all consultations require online payment at the time of booking.
• Payments are processed securely via Safepay.
• Accepted methods include credit/debit cards (Visa, Mastercard) and local mobile wallets (Easypaisa, JazzCash).
• Your payment is encrypted with industry-standard 256-bit SSL encryption.

2. Five-Minute Queue Hold
When you tap "Pay & Book Token", we temporarily hold your queue position for 5 minutes so you can enter payment details without anyone taking your spot. If you change your mind or the countdown expires, the hold is safely cleared with zero charge to your account.

3. Non-Refundable Fee Policy
Once your payment is approved and your official queue token number is assigned, the consultation fee is non-refundable.
Why?
• Outpatient queues operate on limited daily capacity.
• Booking a token reserves dedicated consultation minutes with your chosen doctor.
• Once reserved, other patients who need medical attention cannot take that slot.
• Because this time is held exclusively for you, the fee cannot be refunded if you decide to cancel or miss your consultation.

4. What Happens If You Cancel?
• You can tap "Cancel my token" from the Live Tracking screen anytime before your turn.
• Before you confirm, you will see a clear reminder of the non-refundable amount you paid.
• Cancelling frees up the doctor's queue, helping other patients get seen sooner. However, the fee remains non-refundable.

5. When Full Refunds Do Apply
You will never lose your money if an appointment cannot be fulfilled due to the clinic or doctor:
• Doctor unavailability or unexpected medical emergency.
• Complete shift cancellation or clinic closure.
• Technical queue faults preventing your consultation.
In these circumstances, our team coordinates with the clinic to issue a 100% refund to your original payment method or schedule a complimentary priority token.

6. Need Assistance?
If you experienced an accidental double payment or payment gateway timeout, reach out to us at support@clinicq.com with your transaction tracker. We typically respond within 24 hours.
''';
  }

  @override
  Future<String> getRegulations() async {
    return '''
Regulations on Booking Activities
Last updated: November 2026

To ensure a smooth, transparent, and fair queue for all patients, please observe the following regulations:

1. Fair Queue Order: Tokens are issued in strict first-come, first-served sequence upon payment confirmation. Token numbers cannot be traded, transferred, or artificially moved up.
2. Non-Refundable Consultation Fee: Online payment is required to hold your token. All issued tokens are non-refundable. Voluntarily cancelling your token surrenders your queue position without a refund.
3. Arriving on Time: Patients are required to arrive at the clinic at least 10 minutes prior to their estimated consultation time. Live queue progress can be monitored in real time on the Tracking screen.
4. Missed Turns (No-Show): If you are not present when your token is called after reasonable announcement, the clinic may skip or close your token to keep other patients on schedule. Missed appointments are not eligible for a refund.
5. Provider Cancellations: If a doctor cancels their scheduled hours or the clinic closes unexpectedly, all booked patients will receive an immediate free rebooking or a full refund.
''';
  }

  @override
  Future<String> getComplaintHandling() async {
    return '''
Complaint Handling Process

At ClinicQ, we strive to provide the best possible experience. If you have a grievance:
1. Submit a complaint: Email support@clinicq.com with details of your experience, clinic name, and reservation token.
2. Review period: Our support representatives will investigate the incident and reply within 24 to 48 hours.
3. Resolution: We work directly with clinic managers to rectify queue tracking errors or booking discrepancies.
''';
  }

  @override
  Future<String> getAbout() async {
    return '''
About ClinicQ

ClinicQ is a modern healthcare app designed to eliminate long clinic waiting room times. By providing real-time queue status updates, patients can check-in remotely and track their position in the queue live.

Version: 1.0.0
Developer: Advanced Agentic Coding
Powered by Supabase and Drift SQLite Cache.
''';
  }
}

final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  return ContentRepositoryImpl();
});
