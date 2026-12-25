/// English strings for donate and donor impact (later localisation).
abstract final class ImpactCopy {
  static const tripImpact = 'Donor Impact';
  static const tripImpactBlurb =
      'See where your tips and donations went — people paid, projects supported, and estimated local spend.';
  static const donate = 'Donate';
  static const donateBlurb = 'Support a local conservation or community project with your VirungaPass Wallet.';
  static const spentLocally = 'Estimated spent locally';
  static const peoplePaid = 'People paid';
  static const projectsSupported = 'Projects supported';
  static const byCategory = 'By category';
  static const byRecipient = 'By recipient type';
  static const receiptTitle = 'Donor impact';
  static const downloadPdf = 'Share / print';
  static const taxNote = 'Not a tax receipt';
  static const emptyImpact = 'No donor impact yet. Send a tip or donate to see your totals here.';
  static const emptyReceipts = 'No donor impact records yet.';
  static const shareTitle = 'Share my donor impact';
  static const sharePreviewBlurb = 'Totals and project names only — no names, phones, or tip details.';
  static const generateLink = 'Create share link';
  static const revokeLink = 'Revoke link';
  static const projects = 'Donate';
  static const projectUpdates = 'Latest updates';
  static const roundupToggle = 'Round up and donate';
  static const viewImpactReceipt = 'View donor impact';
  static const receiptsList = 'Donor Impact';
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
