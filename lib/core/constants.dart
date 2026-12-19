class Roles {
  static const customer = 'customer';
  static const staff = 'staff';
}

class OrderStatus {
  static const awaitingPayment = 'Awaiting Payment';
  static const pendingVerification = 'Pending Verification';
  static const paid = 'Paid';
  static const queued = 'Queued for Printing';
  static const printing = 'Printing';
  static const readyForPickup = 'Ready for Pickup';
  static const completed = 'Completed';
  static const cancelled = 'Cancelled';

  /// Order of the normal workflow.
  static const timeline = [
    awaitingPayment,
    pendingVerification,
    paid,
    queued,
    printing,
    readyForPickup,
    completed,
  ];

  /// Statuses that must NEVER be reached before payment is verified.
  static const needsVerifiedPayment = [queued, printing, readyForPickup, completed];

  static const active = [awaitingPayment, pendingVerification, paid, queued, printing];
}

class PaymentStatus {
  static const unpaid = 'unpaid';
  static const pending = 'pending_verification';
  static const verified = 'verified';
  static const rejected = 'rejected';
}

class PaymentMethod {
  static const gcash = 'gcash';
  static const cash = 'cash';
}

const paperSizes = ['Short (8.5x11)', 'A4', 'Legal (8.5x14)', '4R', '5R', '8R'];
const colorModes = ['Black & White', 'Color'];
const sidesOptions = ['Single-sided', 'Double-sided'];
const paperTypes = ['Bond paper', 'Photo paper', 'Special paper'];
