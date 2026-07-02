import Foundation
import Supabase

/// Single shared Supabase client. Everything that touches the backend goes
/// through `SupabaseManager.shared.client`.
final class SupabaseManager {
    static let shared = SupabaseManager()

    let client: SupabaseClient

    private init() {
        let urlString = AppSecrets.supabaseURL.isEmpty
            ? "https://placeholder.supabase.co"
            : AppSecrets.supabaseURL
        let key = AppSecrets.supabaseAnonKey.isEmpty
            ? "placeholder-anon-key"
            : AppSecrets.supabaseAnonKey

        client = SupabaseClient(
            supabaseURL: URL(string: urlString)!,
            supabaseKey: key
        )
    }
}
