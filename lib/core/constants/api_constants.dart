class ApiConstants {
  static const String baseUrl    = 'https://hcsc4avcce.sharedwithexpose.com/api';

  // Auth
  static const String register          = '/register';
  static const String login             = '/login';
  static const String logout            = '/logout';
  static const String me                = '/me';
  static const String forgotPassword    = '/forgot-password';
  static const String resetPassword     = '/password/reset';
  static const String resendVerification= '/email/resend';

  // Profile
  static const String profile           = '/profile';
  static const String changePassword    = '/profile/password';
  static const String cancelEmailChange    = '/profile/email/pending'; // ← new


  // Sprint 2+ (placeholders)
  static const String receipts          = '/receipts';
  static const String scan              = '/receipts/scan';
  static const String categories        = '/categories';
  static const String budgets           = '/budgets';
  static const String dashboard         = '/dashboard';
  static const String chat              = '/assistant/chat';


}