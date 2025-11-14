import 'package:supabase_flutter/supabase_flutter.dart';

class SB {
  static SupabaseClient get i => Supabase.instance.client;

  static Future<void> init() async {
    await Supabase.initialize(
      url: 'https://wyqvwzdxzjnnujlsibvy.supabase.co',
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Ind5cXZ3emR4empubnVqbHNpYnZ5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTM5NjIyMTksImV4cCI6MjA2OTUzODIxOX0.sCSJn6eUJ3aUNLVehe1AlkOEZqmi8GKI7Ei5Czvsh_Y',
      realtimeClientOptions: const RealtimeClientOptions(eventsPerSecond: 5),
    );
  }
}
