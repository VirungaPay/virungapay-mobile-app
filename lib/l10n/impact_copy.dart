/// English strings for impact receipts (later localisation).
abstract final class ImpactCopy {
  static const tripImpact = 'Trip impact';
  static const tripImpactBlurb =
      'See where your trip money went — tips, donations, and estimated local spend.';
  static const spentLocally = 'Estimated spent locally';
  static const peoplePaid = 'People paid';
  static const projectsSupported = 'Projects supported';
  static const byCategory = 'By category';
  static const byRecipient = 'By recipient type';
  static const receiptTitle = 'Impact receipt';
  static const downloadPdf = 'Share / print receipt';
  static const taxNote = 'Not a tax receipt';
  static const emptyImpact = 'No impact yet. Send a tip or donate to see your trip totals here.';
  static const emptyReceipts = 'No receipts yet.';
  static const shareTitle = 'Share my impact';
  static const sharePreviewBlurb = 'Totals and project names only — no names, phones, or tip details.';
  static const generateLink = 'Create share link';
  static const revokeLink = 'Revoke link';
  static const projects = 'Projects';
  static const projectUpdates = 'Latest updates';
  static const roundupToggle = 'Round up and donate';
  static const viewImpactReceipt = 'View impact receipt';
  static const receiptsList = 'Impact receipts';
  static const loading = 'Loading…';
  static const back = 'Back';

  static String individualsVsFees(String individuals, String rest) =>
      'Estimated $individuals went to individuals; $rest went to operators, projects, and fees.';

  static String roundupBlurb(String amount, String project) =>
      'Add $amount for $project. Off by default.';

  static String category(String key) {
    switch (key) {
      case 'livelihoods':
        return 'Livelihoods';
      case 'conservation':
        return 'Conservation';
      case 'community':
        return 'Community';
      case 'operations':
        return 'Operations';
      default:
        return key.replaceAll('_', ' ');
    }
  }

  static String recipientType(String key) {
    switch (key) {
      case 'individual':
        return 'Individuals';
      case 'operator':
        return 'Operators';
      case 'community_project':
        return 'Community projects';
      case 'platform_fee':
        return 'Platform fees';
      case 'partner_fee':
        return 'Partner fees';
      default:
        return key.replaceAll('_', ' ');
    }
  }
}
