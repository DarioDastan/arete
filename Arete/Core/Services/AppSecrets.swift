import Foundation

/// Backend configuration.
///
/// The Supabase **anon** key is publishable (it's protected by Row Level
/// Security), so it's safe to keep in the client. Paste the new project's
/// values here once the Supabase project is created. While these are empty the
/// app still runs — auth calls just fail with an on-screen notice.
enum AppSecrets {
    static let supabaseURL = "https://ztrsihhlwmgeihmvmquj.supabase.co"
    static let supabaseAnonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inp0cnNpaGhsd21nZWlobXZtcXVqIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODI5NDE4ODksImV4cCI6MjA5ODUxNzg4OX0.a5Xnuy51KZeD18vnyxwHHU1BzFLkOPsjURnH9_NjSDo"

    static var isConfigured: Bool {
        !supabaseURL.isEmpty && !supabaseAnonKey.isEmpty
    }
}
