class AppConstants {
  // App Info
  static const String appName = 'SOP Karyawan';
  static const String appVersion = '1.0.0';

  // Spacing
  static const double spacingXS = 4.0;
  static const double spacingS = 8.0;
  static const double spacingM = 16.0;
  static const double spacingL = 24.0;
  static const double spacingXL = 32.0;

  // Border Radius
  static const double radiusS = 8.0;
  static const double radiusM = 12.0;
  static const double radiusL = 16.0;

  // Icon Sizes
  static const double iconS = 20.0;
  static const double iconM = 24.0;
  static const double iconL = 32.0;

  // Font Sizes
  static const double fontS = 12.0;
  static const double fontM = 14.0;
  static const double fontL = 16.0;
  static const double fontXL = 20.0;
  static const double fontXXL = 24.0;

  // PDF Font Sizes
  static const double pdfTitleFontSize = 24.0;
  static const double pdfHeaderFontSize = 18.0;
  static const double pdfBodyFontSize = 12.0;
  static const double pdfTableFontSize = 10.0;
}

enum ExecutionStatus {
  inProgress,
  completed,
  cancelled;

  String get displayName {
    switch (this) {
      case ExecutionStatus.inProgress:
        return 'Sedang Berjalan';
      case ExecutionStatus.completed:
        return 'Selesai';
      case ExecutionStatus.cancelled:
        return 'Dibatalkan';
    }
  }
}
