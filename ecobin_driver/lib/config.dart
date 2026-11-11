class AppConfig {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://qoiseovgzvglutfoqjgz.supabase.co',
  );
  static const supabaseKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFvaXNlb3ZnenZnbHV0Zm9xamd6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTM1OTM4OTcsImV4cCI6MjEwOTE2OTg5N30.2WPISbtNbvoIgClvIv39mBd7i0lllZeufuJw4Mjy5ZE',
    ),
  );

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;
}
