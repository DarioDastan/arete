import SwiftUI

/// AsyncImage replacement for feed photos and avatars. AsyncImage cancels its
/// download when a lazy cell scrolls out of the viewport and then latches in
/// the failure phase with no retry — posts came back with a permanently grey
/// photo box. This view keeps decoded images in a shared cache and re-kicks
/// the load whenever it appears without one.
struct RemoteImage<Content: View>: View {
    let url: URL
    @ViewBuilder var content: (Image?) -> Content

    @State private var image: UIImage?

    private static var cache: NSCache<NSURL, UIImage> { RemoteImageCache.shared }

    var body: some View {
        // The ZStack guarantees a view that appears even when `content`
        // returns nil pre-load (e.g. `image?.resizable()`) — .task never
        // fires on a nonexistent view, which left avatars stuck unloaded.
        ZStack {
            content(image.map(Image.init(uiImage:)))
        }
        .task(id: url) {
            guard image == nil else { return }
            await load()
        }
    }

    private func load() async {
        if let hit = Self.cache.object(forKey: url as NSURL) {
            image = hit
            return
        }
        for attempt in 0..<2 {
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                if let ui = UIImage(data: data) {
                    Self.cache.setObject(ui, forKey: url as NSURL)
                    image = ui
                }
                return
            } catch is CancellationError {
                return  // scrolled away; .task refires on next appear
            } catch {
                if attempt == 0 {
                    try? await Task.sleep(nanoseconds: 400_000_000)
                }
            }
        }
    }
}

enum RemoteImageCache {
    static let shared: NSCache<NSURL, UIImage> = {
        let cache = NSCache<NSURL, UIImage>()
        cache.totalCostLimit = 64 * 1024 * 1024
        return cache
    }()
}
